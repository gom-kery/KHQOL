local K=_G.KHQOL
local A=K.modules.chatAutomation;local P=A.partyRules
local call=K.PublicCall
local echoes={PARTY={"CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER"},RAID={"CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER"},GUILD={"CHAT_MSG_GUILD"}}
local lifecycle={"PLAYER_LEAVING_WORLD","GROUP_JOINED","GROUP_LEFT","GROUP_ROSTER_UPDATE","PLAYER_GUILD_UPDATE","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}
local function cancel(timer) if timer and type(timer.Cancel)=="function" then pcall(timer.Cancel,timer) end end
function P:FinishOutput(b,status,silent)
  if self.outputBatch~=b then return end
  self.outputBatch=nil;self.outputBusy=nil;b.status=status
  cancel(b.timeout);cancel(b.continuation)
  for event in pairs(b.events) do self.sendEvents:UnregisterEvent(event) end
  self.lastOutput={status=status,requested=b.sent,confirmed=b.confirmed,total=#b.chunks}
  if not silent then
    A:Message(b.sent.."/"..#b.chunks.."줄 전송 요청 뒤 중단했습니다. 수신 확인 또는 채팅 API 제한을 확인하세요. 남은 줄은 자동 재전송하지 않습니다.")
  end
end
function P:CancelOutput(reason,silent)
  if self.outputBatch then self:FinishOutput(self.outputBatch,reason or "cancelled",silent) end
end
function P:OutputCurrent(b)
  if self.outputBatch~=b or A:GetCharacterData()~=b.owner or K.profileGeneration~=b.generation then return false end
  local entry=self:Find(b.id)
  return entry==b.entry and entry.body==b.body and (entry.channel or "PARTY")==b.channel
    and A:GetDB().chatPrefixes==b.prefixes and A:GetPrefix(b.channel)==b.prefix and self:CanSend(b.channel)
end
function P:ConfirmOutput(b,lineID)
  if self.outputBatch~=b or not b.awaiting then return end
  if not self:OutputCurrent(b) then self:FinishOutput(b,"changed");return end
  b.awaiting=false;b.seen[lineID]=true;b.confirmed=b.confirmed+1;cancel(b.timeout);b.timeout=nil
  if b.index==#b.chunks then self:FinishOutput(b,"self_echo_complete",true);return end
  b.index=b.index+1
  -- Only one message is in flight. Leave the incoming chat callback before
  -- requesting the next line; never wait for combat to end or retry a block.
  b.continuation=C_Timer.NewTimer(.05,function()
    if P.outputBatch~=b then return end
    b.continuation=nil;P:SendOutputStep(b)
  end)
end
function P:SendOutputStep(b)
  if not self:OutputCurrent(b) then self:FinishOutput(b,"changed");return end
  b.expected=b.payloads[b.index];b.awaiting=true;b.echoInCall=nil;b.blocked=nil
  b.timeout=C_Timer.NewTimer(4,function()
    if P.outputBatch==b then P:FinishOutput(b,"unconfirmed") end
  end)
  b.inCall=true
  local ok,status=pcall(A.SendGroupMessage,A,b.chunks[b.index],b.channel)
  b.inCall=false
  if self.outputBatch~=b then return end
  if not ok then status="error" end
  if b.blocked then status="restricted" end
  if status~="ok" then self:FinishOutput(b,status);return end
  b.sent=b.sent+1;K.UsageDiagnostics:Emit("feature.party.chat_request","request","click")
  if b.echoInCall then self:ConfirmOutput(b,b.echoInCall) end
end
function P:OutputEvent(event,...)
  local b=self.outputBatch;if not b then return end
  if b.echoes[event] then
    local body=select(1,...);local lineID=select(11,...);local guid=select(12,...)
    -- Incoming chat can be secret. Do not coerce, log, or compare unreadable
    -- values, and never identify a sender by a localized/private name.
    if not b.awaiting or not K.IsPublicValue(body) or type(body)~="string" or not K.IsPublicValue(guid) or type(guid)~="string"
      or not K.IsPublicNumber(lineID) or b.seen[lineID] then return end
    if guid~=b.guid or body~=b.expected then return end
    if b.inCall then b.echoInCall=lineID else self:ConfirmOutput(b,lineID) end
  elseif event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
    local fn=select(2,...)
    if b.inCall and K.IsPublicValue(fn) and type(fn)=="string" and fn:find("SendChatMessage",1,true) then b.blocked=true end
  elseif event=="PLAYER_LEAVING_WORLD" or event=="GROUP_JOINED" or event=="GROUP_LEFT" then
    self:FinishOutput(b,"world_or_group_changed")
  elseif event=="PLAYER_GUILD_UPDATE" and b.channel=="GUILD" then
    self:FinishOutput(b,"guild_changed")
  elseif event=="GROUP_ROSTER_UPDATE" and not self:OutputCurrent(b) then
    self:FinishOutput(b,"group_changed")
  end
end
function P:StartOutput(entry,channel,chunks)
  if #chunks==1 then
    self.outputBusy=true
    local ok,status=pcall(A.SendGroupMessage,A,chunks[1],channel)
    self.outputBusy=nil
    if not ok then status="error" end
    if status~="ok" then A:Message("채팅 API 또는 전송 제한으로 요청하지 못했습니다.");return status,0 end
    K.UsageDiagnostics:Emit("feature.party.chat_request","request","click");return "request",1
  end
  local guid=call(UnitGUID,"player")
  if type(guid)~="string" or guid=="" or not C_Timer or type(C_Timer.NewTimer)~="function" then
    A:Message("줄별 수신 확인에 필요한 공개 정보/API를 확인할 수 없습니다.");return "unavailable",0
  end
  if not self.sendEvents then
    self.sendEvents=CreateFrame("Frame")
    self.sendEvents:SetScript("OnEvent",function(_,event,...) P:OutputEvent(event,...) end)
  end
  local b={entry=entry,id=entry.id,body=entry.body,channel=channel,chunks=chunks,payloads={},guid=guid,
    owner=A:GetCharacterData(),generation=K.profileGeneration,prefixes=A:GetDB().chatPrefixes,prefix=A:GetPrefix(channel),
    index=1,sent=0,confirmed=0,events={},echoes={},seen={}}
  self.outputBatch=b;self.outputBusy=true;self.draftProgress=nil
  for i,line in ipairs(chunks) do b.payloads[i]=A:PrepareMessage(line,channel) end
  local registered=0
  for _,event in ipairs(echoes[channel]) do
    if pcall(self.sendEvents.RegisterEvent,self.sendEvents,event) then b.events[event]=true;b.echoes[event]=true;registered=registered+1 end
  end
  if registered==0 then self:FinishOutput(b,"unavailable");return "unavailable",0 end
  for _,event in ipairs(lifecycle) do
    if pcall(self.sendEvents.RegisterEvent,self.sendEvents,event) then b.events[event]=true end
  end
  self:SendOutputStep(b) -- The first line remains on the explicit click stack.
  return b.status and b.status~="self_echo_complete" and b.status or "request",b.sent
end
