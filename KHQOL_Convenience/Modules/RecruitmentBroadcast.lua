local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local W=P.whispers
local B={active=false};W.broadcast=B
local intervals={[20]=true,[30]=true,[45]=true,[60]=true}
function B:IsExcludedChannel(name)
  if not P:Text(name) then return true end
  local base=(name:lower():match("^([^%-]+)") or ""):gsub("%s","")
  return base=="수비" or base=="지역수비" or base=="세계수비" or base=="거래지역" or base=="localdefense" or base=="worlddefense" or base=="defense" or base=="tradeservices" or base=="trade(services)"
end
function B:DB() return P:DB().broadcast end
-- Validate each vararg before inspecting it; channel numbers are resolved anew
-- for every send, never persisted or inferred from a localized channel label.
function B:Channels()
  if type(GetChannelList)~="function" then return nil,"채널 조회 API 미지원" end
  local values={pcall(GetChannelList)}
  if values[1]~=true then return nil,"채널 정보 확인 불가" end
  local found={}
  for i=2,#values,3 do
    local id,name,disabled=values[i],values[i+1],values[i+2]
    if not P:Number(id) or id<1 or id%1~=0 or not P:Text(name) or name=="" or #name>128
      or name:find("[%z\1-\31\127|]") or not K.IsPublicValue(disabled) or type(disabled)~="boolean" then
      return nil,"제한되거나 불확실한 채널 정보"
    end
    if #found>=20 then return nil,"채널 20개 초과 · 채널 설정 정리 필요" end
    if C_ChatInfo and (type(C_ChatInfo.IsChannelRegional)=="function" or type(C_ChatInfo.IsRegionalServiceAvailable)=="function") then
      local regional=P:Read(C_ChatInfo.IsChannelRegional,id)
      if type(regional)~="boolean" then return nil,"지역 채널 정보 확인 불가" end
      if regional and P:Read(C_ChatInfo.IsRegionalServiceAvailable)~=true then disabled=true end
    end
    if not self:IsExcludedChannel(name) then found[#found+1]={id=id,name=name,disabled=disabled} end
  end
  return found
end
function B:Count(value)
  if not P:Text(value) then return nil end
  local valid=K.modules.chatAutomation:ValidateText(value,4096,4096)
  -- Counter includes spaces in the field; validation itself trims for sending.
  if not valid then return nil end
  local _,count=value:gsub("[^\128-\191]","")
  return count
end
function B:Message(value)
  local clean,why=K.modules.chatAutomation:ValidateText(value,60,255)
  if not clean then return nil,why end
  local count=self:Count(value)
  if not count or count>60 then return nil,"60글자까지 입력하세요." end
  return clean
end
function B:Stop(reason)
  self.active=false;self.due=false;P:Cancel(self,"send")
  self.status=reason or "모집 중단"
  if self.events then
    self.events:UnregisterEvent("PLAYER_LEAVING_WORLD")
    self.events:UnregisterEvent("CHANNEL_UI_UPDATE")
  end
  if W.collecting then W:Stop(self.status) end
  W:QueueRefresh()
end
function B:Edited()
  self:Stop("설정 변경 · 모집 버튼을 눌러 다시 시작하세요.")
  P:Changed()
end
function B:SetMessage(value)
  local clean,why=self:Message(value)
  if not clean then return nil,why end
  self:DB().message=clean;self:Edited();return true
end
function B:SetInterval(value)
  if not P:Number(value) or not intervals[value] then return false end
  self:DB().interval=value;self:Edited();return true
end
function B:SetChannel(name,enabled)
  if not P:Text(name) or name=="" or #name>128 or name:find("[%z\1-\31\127|]") then return false end
  local count=0;for _,v in pairs(self:DB().channels) do if v then count=count+1 end end
  if enabled and count>=20 and not self:DB().channels[name] then return false end
  self:DB().channels[name]=enabled==true or nil;self:Edited();return true
end
function B:Ready()
  if not P:DB().whisperEnabled then return nil,"귓속말 신청 관리를 켜세요." end
  if not C_Timer or type(C_Timer.NewTimer)~="function" then return nil,"발송 예약 API 미지원" end
  if not C_ChatInfo or type(C_ChatInfo.SendChatMessage)~="function" then return nil,"채널 전송 API 미지원" end
  local allowed,why=W:ChatAllowed();if not allowed then return nil,why end
  local cfg=self:DB()
  local body,errorText=self:Message(self.draft~=nil and self.draft or cfg.message)
  if not body or body=="" then return nil,errorText or "모집 메시지를 입력하세요." end
  if not P:Table(cfg.channels) then return nil,"채널 설정 확인 불가" end
  local available,errorText=self:Channels();if not available then return nil,errorText end
  local targets,byName={},{}
  for _,channel in ipairs(available) do byName[channel.name]=channel end
  for name,selected in pairs(cfg.channels) do
    if not P:Text(name) or not K.IsPublicValue(selected) then return nil,"채널 설정 확인 불가" end
    if selected and not self:IsExcludedChannel(name) then
      local channel=byName[name]
      if not channel or channel.disabled then return nil,"선택 채널 이용 불가 · 필터·설정 확인" end
      targets[#targets+1]=channel
    end
  end
  if #targets==0 then return nil,"필터·설정에서 발송 채널을 선택하세요." end
  table.sort(targets,function(a,b) return a.id<b.id end)
  return {body=body,targets=targets}
end
-- This function is called by click handlers only. No timer/event calls chat.
function B:SendFromClick()
  if not self.active or not self.due then return false end
  self.due=false
  local generation=K.profileGeneration
  local ready,why=self:Ready();if not ready then self:Stop(why);return end
  for _,channel in ipairs(ready.targets) do
    if not self.active or generation~=K.profileGeneration then return end
    local allowed,why=W:ChatAllowed()
    if not allowed or not P:DB().whisperEnabled then self:Stop(why or "기능 OFF");return end
    -- Native restrictions remain authoritative. Never call a legacy fallback,
    -- secure wrapper, macro or confirmation-click path after a rejection.
    local ok,result=pcall(C_ChatInfo.SendChatMessage,ready.body,"CHANNEL",nil,tostring(channel.id))
    if not ok or not K.IsPublicValue(result) or result==false then self:Stop("발송 거절 또는 제한 · OFF");return end
  end
  if not self.active or generation~=K.profileGeneration then return end
  self.status="발송 요청 · 서버 반영 미확인"
  W:QueueRefresh()
  -- The live Forever client blocked the old timed SendChatMessage path.
  -- A due timer only updates presentation; no chat draft/send/secure action.
  -- Manual-only mode: a one-second duplicate-click lock, not an ad interval.
  -- The legacy interval setting/setter is retained but no longer required.
  P:Later(self,"send",1,function()
    if not B.active then return end
    B.due=true;B.status="메시지 발송 버튼 또는 단축키로 직접 보내세요."
    W:QueueRefresh()
  end)
  return true
end
function B:Start()
  if self.active then return true end
  local ready,why=self:Ready();if not ready then self:Stop(why);return nil,why end
  if not self.events then
    self.events=CreateFrame("Frame")
    self.events:SetScript("OnEvent",function(_,event)
      if not B.active then return end
      if event=="PLAYER_LEAVING_WORLD" then B:Stop("화면 전환 · 발송 OFF")
      else local ready,why=B:Ready();if not ready then B:Stop(why) end;W:RefreshBroadcastChannels() end
    end)
  end
  local ok=pcall(self.events.RegisterEvent,self.events,"PLAYER_LEAVING_WORLD")
  local channelsOK=pcall(self.events.RegisterEvent,self.events,"CHANNEL_UI_UPDATE")
  if not ok or not channelsOK then self:Stop("채널 상태 이벤트 미지원");return nil,self.status end
  W:Start()
  if not W.collecting then self:Stop(W.status or "귓속말 수집 시작 불가");return nil,self.status end
  self.active=true;self.due=true;self:SendFromClick();return self.active,self.status
end
function B:Toggle()
  if self.active then self:Stop();return end
  local ok,why=self:Start()
  if not ok then K.modules.generalConvenience:Message(why) end
end

-- Native key bindings dispatch this only on a user key press. No default key,
-- override binding, RunBinding, timer, macro or automatic start is installed.
BINDING_NAME_KHQOL_SEND_RECRUITMENT_MESSAGE="모집글 발송"
function KHQOL_SendRecruitmentMessage()
  if not B.active or not B.due then return end
  B:SendFromClick();W:QueueRefresh()
end
