local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local W={rows={},byName={},seen={},lineOrder={},total=0,collecting=false}
P.whispers=W
function W:ChatAllowed()
  if not C_ChatInfo or type(C_ChatInfo.InChatMessagingLockdown)~="function" then return nil,"채팅 제한 조회 미지원" end
  local locked=P:Read(C_ChatInfo.InChatMessagingLockdown)
  if locked~=false then return nil,"채팅 정보 제한 · 수집 보류" end
  return true
end
function W:Stop(reason)
  self.collecting=false;self.status=reason or "수집 중지"
  if self.broadcast and self.broadcast.active then self.broadcast:Stop(reason or "수집 중지 · 모집 중단") end
  if self.events then self.events:UnregisterEvent("CHAT_MSG_WHISPER") end
  self:SyncGroupEvent();self:QueueRefresh()
end
function W:Start()
  if not P:DB().whisperEnabled then return end
  if not C_Timer or type(C_Timer.NewTimer)~="function" then self:Stop("화면 갱신 예약 API 미지원");return end
  local ok,why=self:ChatAllowed();if not ok then self:Stop(why);return end
  if #self.rows>=200 or self.total>=1000 then self:Stop("보관 한도 도달 · 목록 비우기 필요");return end
  self:Configure()
  local registered=pcall(self.events.RegisterEvent,self.events,"CHAT_MSG_WHISPER")
  if not registered then self:Stop("귓속말 이벤트 미지원");return end
  self.collecting=true;self.status="수집 중 · 일반 귓속말 전체";self:SyncGroupEvent();self:QueueRefresh()
end
function W:ClearBindings()
  if not self.frame then return end
  GameTooltip:Hide();GameTooltip:ClearLines()
  for _,row in ipairs(self.frame.pool) do
    row.entry=nil;if row.text then row.text:SetText("") end
    for _,label in ipairs(row.labels or {}) do label:SetText("") end
    if row.reject then row.reject:SetText("거절") end;row.invite:SetText("초대");row:Hide()
  end
end
function W:Clear(force)
  if self.collecting and not force then return false,"신청 수집을 중지한 뒤 초기화하세요." end
  self:Stop();P:Cancel(self,"inviteTimeout");P:Cancel(self,"refresh")
  self:ClearBindings()
  self.viewRows=nil;self.rows={};self.byName={};self.seen={};self.lineOrder={};self.total=0;self.status="목록 비움 · 수집 중지"
  if self.frame then self.frame.scroll:SetVerticalScroll(0) end
  self:SyncReplyEvent();self:SyncGroupEvent();self:Refresh();return true
end
function W:Reset()
  if self.broadcast then self.broadcast:Stop("기능/프로필 변경 · 발송 OFF");self.broadcast.draft=nil end
  if self.frame then self.frame.adError=nil end
  self:Clear(true)
  if self.minimapButton and self.minimapButton.moving then self.minimapButton:StopMovingOrSizing();self.minimapButton.moving=nil end
  if self.frame then self.frame:Hide() end
  if self.events then self.events:UnregisterEvent("GROUP_ROSTER_UPDATE");self.events:UnregisterEvent("CHAT_MSG_WHISPER_INFORM") end
end
function W:SyncGroupEvent()
  if not self.events then return end
  local needed=self.collecting or self.frame and self.frame:IsShown()
  if not needed then for _,e in ipairs(self.rows) do if e.pending then needed=true;break end end end
  if needed then self.events:RegisterEvent("GROUP_ROSTER_UPDATE") else self.events:UnregisterEvent("GROUP_ROSTER_UPDATE") end
end
function W:Close()
  if self.frame and self.frame.layoutExpansion then self:ToggleInlineSettings(false) end
  P:Cancel(self,"refresh")
  self:ClearBindings();self.viewRows=nil
  -- Closing hides presentation only. Receive/confirmation ownership follows
  -- collection and pending requests, including when this window is hidden.
  self:SyncGroupEvent()
end

function W:Receive(message,sender,_,_,_,_,_,_,_,_,lineID,guid,bnSenderID)
  if not self.collecting or not P:DB().whisperEnabled then return end
  local ok,why=self:ChatAllowed();if not ok then self:Stop(why);return end
  -- Check before nil tests, length, equality, concatenation or indexing.
  if not P:Text(message) or not P:Text(sender) or not K.IsPublicValue(guid) or not K.IsPublicValue(bnSenderID) then
    self.status="제한된 메시지 건너뜀";self:QueueRefresh();return
  end
  if bnSenderID~=nil and (not P:Number(bnSenderID) or bnSenderID~=0) then return end
  if guid~=nil and (not P:Text(guid) or guid~="" and not guid:match("^Player%-")) then return end
  -- Keep the complete event sender; never use Ambiguate or the message text.
  if sender=="" or #sender>256 or sender:find("[%z\1-\31\127|]") then self.status="발신자 형식 확인 불가";self:QueueRefresh();return end
  -- Forever ChatFrameEditBoxTemplate: bytes=1280, visibleBytes=255,
  -- invisibleBytes=1023. Raw hyperlink-bearing messages exceed 255 bytes.
  -- Preserve whole UTF-8 messages; reject oversize input rather than slicing.
  local max=1280
  if #message>max then self.status="허용 길이 초과 메시지 건너뜀";self:QueueRefresh();return end
  local entry=self.byName[sender]
  if entry and P:Text(guid) and guid~="" and entry.guid and entry.guid~=guid then
    self.status="동일 이름의 식별자 충돌 · 건너뜀";self:QueueRefresh();return
  end
  if P:Number(lineID) and lineID>0 then
    if self.seen[lineID] then return end
    self.seen[lineID]=true;self.lineOrder[#self.lineOrder+1]=lineID
    if #self.lineOrder>1024 then self.seen[table.remove(self.lineOrder,1)]=nil end
  end
  if not entry and #self.rows>=200 or self.total>=1000 then self:Stop("보관 한도 도달 · 수집 중지");return end
  if not entry then
    entry={sender=sender,guid=P:Text(guid) and guid~="" and guid or nil,messages={},state="초대"}
    self.rows[#self.rows+1]=entry;self.byName[sender]=entry
  elseif not entry.guid and P:Text(guid) and guid~="" then entry.guid=guid end
  if #entry.messages>=5 then table.remove(entry.messages,1);self.total=self.total-1 end
  entry.time=date("%H:%M:%S");entry.messages[#entry.messages+1]={time=entry.time,text=message}
  self.total=self.total+1
  if #self.rows>=200 or self.total>=1000 then self:Stop("보관 한도 도달 · 기존 기록 유지") end
  self:ReadClass(entry)
  if entry.rejected then entry.newReply=true;entry.state="거절 후 새 메시지" end
  self:QueueRefresh()
end
function W:IsMember(entry,names,guids)
  if entry.guid and guids[entry.guid] then return true end
  local name=entry.sender
  if not name:find("-",1,true) then
    local realm=P:Read(GetNormalizedRealmName)
    if not P:Text(realm) or realm=="" then return false end
    name=name.."-"..realm
  end
  return names[name]==true
end
function W:UpdateRoster()
  local names,guids=P:Roster();if not names then return end
  for _,entry in ipairs(self.rows) do
    if self:IsMember(entry,names,guids) then entry.state="참여";entry.pending=nil
    elseif entry.state=="참여" then entry.state="초대" end
  end
  self:ScheduleTimeout();self:QueueRefresh()
end
function W:ScheduleTimeout()
  P:Cancel(self,"inviteTimeout")
  local now=P:Read(GetTime);if not P:Number(now) then return end
  local nextTime
  for _,e in ipairs(self.rows) do
    if e.pending then
      if e.pending<=now then e.pending=nil;e.state="응답 확인 안 됨"
      elseif not nextTime or e.pending<nextTime then nextTime=e.pending end
    end
  end
  for _,e in ipairs(self.rows) do
    if e.rejectPending then
      if e.rejectPending.untilTime<=now then e.rejectPending=nil;e.state="거절 · 발송 확인 안 됨"
      elseif not nextTime or e.rejectPending.untilTime<nextTime then nextTime=e.rejectPending.untilTime end
    end
  end
  self:SyncReplyEvent();self:SyncGroupEvent()
  if nextTime then P:Later(self,"inviteTimeout",math.max(.1,nextTime-now),function() W:UpdateRoster();W:Refresh() end) end
end
function W:Invite(entry)
  if not entry or self.byName[entry.sender]~=entry or not P:DB().whisperEnabled then return end
  if entry.pending or entry.rejected then return end
  local names,guids=P:Roster()
  if not names then entry.state="그룹 정보 확인 불가";self:QueueRefresh();return end
  if self:IsMember(entry,names,guids) then entry.state="참여";self:QueueRefresh();return end
  local allowed,why=P:InvitePermission()
  if not allowed then entry.state=why;self:QueueRefresh();return end
  local fn=C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit
  if type(fn)~="function" then entry.state="초대 API 미지원";self:QueueRefresh();return end
  local now=P:Read(GetTime)
  if not P:Number(now) or not C_Timer or type(C_Timer.NewTimer)~="function" then entry.state="대기 시간 확인 불가";self:QueueRefresh();return end
  -- Reserve before the call so a synchronous roster event cannot invite twice.
  entry.pending=now+30;entry.state="초대 요청"
  local ok,result=pcall(fn,entry.sender)
  if not ok or not K.IsPublicValue(result) or result==false then entry.pending=nil;entry.state="요청 거절 또는 제한" end
  self:ScheduleTimeout();self:QueueRefresh()
end
function W:QueueRefresh()
  if not self.frame or not self.frame:IsShown() or self.refreshToken then return end
  P:Later(self,"refresh",0,function() W:Refresh() end)
end
function W:Configure()
  if not self.events then
    self.events=CreateFrame("Frame");self.events:SetScript("OnEvent",function(_,event,...)
      if K.profileApplying then return end
      if event=="CHAT_MSG_WHISPER" then W:Receive(...) elseif event=="CHAT_MSG_WHISPER_INFORM" then W:ReplyConfirmed(...) elseif event=="GROUP_ROSTER_UPDATE" then W:UpdateRoster() end
    end)
  end
  self:UpdateMinimap()
  if not P:DB().whisperEnabled then self:Reset() end
end


function W:ClassOptions()
  if self.classOptions then return self.classOptions end
  local values={}
  for _,id in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}) do
    local labels=LOCALIZED_CLASS_NAMES_MALE
    values[#values+1]={value=id,text=labels and P:Text(labels[id]) and labels[id] or id}
  end
  self.classOptions=values;return values
end
function W:ReadClass(entry)
  if entry.class or not entry.guid then return end
  local _,class=P:Read(GetPlayerInfoByGUID,entry.guid)
  if P:Text(class) then
    for _,option in ipairs(self:ClassOptions()) do if option.value==class then entry.class=class;return end end
  end
end
function W:SetDisplayLimit(value)
  if not P:Number(value) then return end
  P:DB().displayLimit=math.max(10,math.min(80,math.floor(value+.5)));P:Changed()
end
function W:GetDisplayLimit()
  local n=P:DB().displayLimit
  return math.max(10,math.min(80,P:Number(n) and math.floor(n+.5) or 20))
end
function W:FilteredRows()
  local cfg=P:DB();local words={}
  for word in cfg.wordFilter:gsub("，",","):gmatch("[^,]+") do
    word=word:match("^%s*(.-)%s*$"):lower();if word~="" then words[#words+1]=word end
  end
  local classes=false
  for _,option in ipairs(self:ClassOptions()) do if cfg.classes[option.value] then classes=true end end
  local found,total={},0
  for _,entry in ipairs(self.rows) do
    local category=(self.showRejected==true)==(entry.rejected==true)
    local classOK=not classes or entry.class and cfg.classes[entry.class]==true
    local wordOK=#words==0
    if not wordOK then
      for _,msg in ipairs(entry.messages) do
        local lower=msg.text:lower()
        for _,word in ipairs(words) do if lower:find(word,1,true) then wordOK=true;break end end
        if wordOK then break end
      end
    end
    if category and classOK and wordOK then
      total=total+1;if #found<self:GetDisplayLimit() then found[#found+1]=entry end
    end
  end
  return found,total,#words>0 or classes
end
function W:OpenWhisper(entry)
  if not entry or self.byName[entry.sender]~=entry or not P:DB().whisperEnabled then return end
  local chat=K.modules.chatEnhancement
  if not chat or not chat:OpenWhisperDraft(entry.sender,"") then
    self.status="입력 중인 대화 또는 귓속말 입력창을 확인하세요.";self:QueueRefresh()
  end
end
function W:SyncReplyEvent()
  if not self.events then return end
  local pending=false;for _,e in ipairs(self.rows) do if e.rejectPending then pending=true;break end end
  if pending then self.events:RegisterEvent("CHAT_MSG_WHISPER_INFORM") else self.events:UnregisterEvent("CHAT_MSG_WHISPER_INFORM") end
end
function W:ReplyConfirmed(message,target)
  if not self:ChatAllowed() or not P:Text(message) or not P:Text(target) then return end
  local e=self.byName[target]
  if not e then
    local realm=P:Read(GetNormalizedRealmName)
    if P:Text(realm) then
      for _,entry in ipairs(self.rows) do
        if not entry.sender:find("-",1,true) and target==entry.sender.."-"..realm then e=entry;break end
      end
    end
  end
  if e and e.rejectPending and e.rejectPending.text==message then
    e.rejectPending=nil;e.state=e.newReply and "거절 후 새 메시지" or "거절 메시지 발송 확인";self:ScheduleTimeout();self:QueueRefresh()
  end
end
function W:Reject(entry)
  if not entry or self.byName[entry.sender]~=entry or not P:DB().whisperEnabled or entry.pending or entry.state=="참여" then return end
  if entry.rejectPending then return end
  if entry.rejected then
    entry.rejected=nil;entry.newReply=nil;entry.rejectPending=nil;entry.state="초대";self:ScheduleTimeout();self:QueueRefresh();return
  end
  local allowed,why=self:ChatAllowed()
  if not allowed then entry.state=why;self:QueueRefresh();return end
  local clean,errorText=K.modules.chatAutomation:ValidateText(P:DB().rejectMessage,255,255)
  if not clean or clean=="" then entry.state=errorText or "거절 메시지 확인 필요";self:QueueRefresh();return end
  local fn=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  local now=P:Read(GetTime)
  if type(fn)~="function" or not P:Number(now) or not C_Timer or type(C_Timer.NewTimer)~="function" then entry.state="거절 전송 API/예약 확인 불가";self:QueueRefresh();return end
  entry.rejected=true;entry.newReply=nil;entry.state="거절 메시지 발송 요청";entry.rejectPending={text=clean,untilTime=now+10}
  self:SyncReplyEvent()
  local ok,result=pcall(fn,clean,"WHISPER",nil,entry.sender)
  if not ok or not K.IsPublicValue(result) or result==false then
    entry.rejected=nil;entry.rejectPending=nil;entry.state="거절 전송 실패 또는 제한"
  end
  self:ScheduleTimeout();self:QueueRefresh()
end

function W:ActionReason(entry,kind,permission,why,names,guids)
  if not P:DB().whisperEnabled then return "설정 > 생활·소통 > 파티·초대 > 귓속말 신청 관리를 켜세요." end
  if not entry or self.byName[entry.sender]~=entry then return "수신한 신청자가 없습니다. 신청 수집 시작 후 귓속말을 받아 주세요." end
  if entry.pending then return "초대 요청 확인 중입니다. 중복 초대/거절은 보류합니다." end
  if entry.state=="참여" or names and self:IsMember(entry,names,guids) then return "이미 그룹에 참여한 신청자입니다." end
  if kind=="invite" then
    if entry.rejected then return "거절 목록의 신청자입니다. 복원 후 초대하세요." end
    if permission~=true then return why or "초대 권한/그룹 상태 확인 불가" end
    if type(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit)~="function" then return "이 클라이언트의 초대 API를 확인할 수 없습니다." end
  else
    if entry.rejectPending then return "거절 메시지 발신 확인 대기 중입니다." end
    if entry.rejected then return nil end
    local allowed,reason=self:ChatAllowed();if not allowed then return reason end
    if type(C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage)~="function" then return "거절 메시지 전송 API를 확인할 수 없습니다." end
    local clean,reason=K.modules.chatAutomation:ValidateText(P:DB().rejectMessage,255,255)
    if not clean or clean=="" then return reason or "필터·설정에서 거절 메시지를 입력하세요." end
  end
end
