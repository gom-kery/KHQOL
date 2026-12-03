local K=_G.KHQOL
local M=K.modules.generalConvenience
local chat=K.modules.chatAutomation
local calls=K.modules.chatEnhancement
local call=K.PublicCall
local PU=K.PositionUtils
local home,instance=LE_PARTY_CATEGORY_HOME or 1,LE_PARTY_CATEGORY_INSTANCE or 2
local default={enabled=false,inheritGreeting=true,greeting="안녕하세요!",farewell="수고하셨습니다!",size=42,opacity=100,
  position={point="CENTER",relativePoint="CENTER",x=220,y=-160}}
local P={}
M.partyControl=P
M.defaults.partyButton=default

local media="Interface\\AddOns\\KHQOL_Convenience\\Media\\"
local icons={
  solo=media.."party_tab_add_member.tga",
  party=media.."party_tab_members.tga",
  leader=media.."party_tab_marker.tga",
  raid=media.."party_tab_group.tga",
}
local coords={0,68/128,0,70/128}
local labels={PARTY="일반 파티",RAID="공격대",INSTANCE_CHAT="인스턴스 그룹"}

function P:GetDB() return M:GetDB().partyButton end

function P:Appearance()
  local cfg=self:GetDB()
  local size=K.IsPublicNumber(cfg.size) and math.max(24,math.min(96,cfg.size)) or default.size
  local opacity=K.IsPublicNumber(cfg.opacity) and math.max(10,math.min(100,cfg.opacity)) or default.opacity
  return size,opacity/100
end

function P:GetMessage(key)
  local config=self:GetDB()
  if key=="greeting" and config.inheritGreeting then
    local old=chat:GetGreeting()
    if old~="" then return old end
  end
  return chat:ValidateText(config[key],255,255) or default[key]
end

function P:SetMessage(key,value)
  local clean,reason=chat:ValidateText(value,255,255)
  if not clean then M:Message(reason);return end
  local config=self:GetDB()
  config[key]=clean
  if key=="greeting" then config.inheritGreeting=false end
end

function P:ReadMode()
  local inInstance=call(IsInGroup,instance)
  if inInstance==true then
    local raid=call(IsInRaid,instance)==true
    local leader=call(UnitIsGroupLeader,"player",instance)==true
    return leader and "leader" or raid and "raid" or "party","INSTANCE_CHAT",instance,false
  end
  if inInstance~=false then return end
  local grouped,raid=call(IsInGroup,home),call(IsInRaid,home)
  if grouped==false and raid==false then return "solo",nil,nil,true end
  if grouped~=true or type(raid)~="boolean" then return end
  local count=call(GetNumGroupMembers,home)
  local capacity=raid and 40 or 5
  if not K.IsPublicNumber(count) or count<2 or count>capacity or count%1~=0 then return end
  local leader=call(UnitIsGroupLeader,"player",home)
  if count<capacity and type(leader)~="boolean" then return end
  return leader==true and "leader" or raid and "raid" or "party",raid and "RAID" or "PARTY",home,
    leader==true and count<capacity
end

function P:SayInviteRequest()
  local message="초대 부탁 드립니다!"
  local status=chat:SendGroupMessage(message,"SAY")
  if status=="ok" then
    K.UsageDiagnostics:Emit("feature.party.chat_request","request","click")
    K.UsageDiagnostics:Emit("feature.party.execute","request","click")
  elseif status=="restricted" and chat:OpenGroupDraft(message,"SAY") then
    K.UsageDiagnostics:Emit("feature.party.draft","draft","click")
    M:Message("초대 요청을 일반 대화 입력창에 넣었습니다. Enter로 전송하세요.")
  else M:Message("일반 대화로 초대 요청을 전송할 수 없습니다.") end
end

function P:InviteTarget(solo)
  local exists=call(UnitExists,"target")
  if exists==false then
    if solo then self:SayInviteRequest() else M:Message("대상이 없습니다.") end
    return
  end
  if exists~=true or call(UnitIsPlayer,"target")~=true or call(UnitIsFriend,"player","target")~=true
    or call(UnitIsUnit,"target","player")~=false then
    M:Message("초대할 수 있는 우호 플레이어를 선택해 주세요.");return
  end
  local grouped=call(UnitInAnyGroup,"target",home)
  local joining=solo and grouped==true
  if not joining and (grouped~=false or call(UnitInAnyGroup,"target",instance)~=false) then
    M:Message("대상이 이미 그룹에 속했거나 그룹 상태를 확인할 수 없습니다.");return
  end
  local name=calls:ReadUnitWhisperName("target")
  if not name then M:Message("초대할 대상의 전체 이름을 확인할 수 없습니다.");return end
  if joining then
    local status=calls:SubmitPartyJoinRequest(name)
    if status=="ok" then K.UsageDiagnostics:Emit("feature.party.execute","request","click")
    elseif status~="recent" then M:Message("파티 참여 요청을 보낼 수 없습니다. 우클릭 기본 메뉴의 지원·접근 상태를 확인하세요.") end
    return
  end
  local info=C_PartyInfo
  if type(info and info.InviteUnit)~="function" then M:Message("파티 초대 API를 사용할 수 없습니다.");return end
  if call(IsInGroup,home)==true and call(info.CanInvite)~=true then
    M:Message("현재 초대 권한을 확인할 수 없습니다.");return
  end
  local status=calls:SubmitPartyInvite(name)
  if status=="ok" then K.UsageDiagnostics:Emit("feature.party.execute","request","click") end
  if status~="ok" and status~="recent" then M:Message("파티 초대 요청을 보낼 수 없습니다.") end
end

function P:LeaveAfterFarewell(channel,category,delay)
  local ticket={category=category,profile=K.profileGeneration}
  self.leaveRequest=ticket
  local function leave()
    if self.leaveRequest~=ticket then return end
    local _,latest,group=self:ReadMode()
    if not self:GetDB().enabled or ticket.profile~=K.profileGeneration or latest~=channel or group~=category then
      self.leaveRequest=nil;return
    end
    local api=C_PartyInfo and C_PartyInfo.LeaveParty
    local usageStatus=K.ReadPublicAPI(api,category)
    if usageStatus=="ok" or usageStatus=="error" then K.UsageDiagnostics:Emit("feature.party.execute","request","click") end
    if usageStatus~="ok" then
      M:Message("탈퇴 요청이 차단되었습니다. 우클릭으로 기본 파티 메뉴를 열어 탈퇴할 수 있습니다.")
    end
    C_Timer.After(2,function() if P.leaveRequest==ticket then P.leaveRequest=nil end end)
  end
  if delay then C_Timer.After(1,leave) else leave() end
end

-- Prepare attributes only. The inherited secure OnClick opens Blizzard's
-- menu using SECURE_ACTIONS.togglemenu; addon Lua never calls UnitPopup here.
function P:OpenPartyMenu(button)
  if not button or button~=self.button or call(InCombatLockdown)~=false then return false end
  button:SetAttribute("*type2",nil)
  if not self.secureMenu or button~=self.button or not self:GetDB().enabled
    or K.PositionEditor.active or button.positionMoving then return false end
  if call(button.GetAttribute,button,"state-khqolcombat")~="idle" then
    self.menuReason="기본 메뉴의 보안 상태를 확인할 수 없습니다.";return false
  end
  if type(UnitPopup_OpenMenu)~="function" then self.menuReason="기본 파티 메뉴 API를 사용할 수 없습니다.";return false end
  local exists=call(UnitExists,"target")
  if type(exists)~="boolean" then self.menuReason="대상 정보를 확인할 수 없습니다.";return false end
  local unit="player"
  if exists then
    local own,player,friendly=call(UnitIsUnit,"target","player"),call(UnitIsPlayer,"target"),call(UnitIsFriend,"player","target")
    if type(own)~="boolean" or type(player)~="boolean" or type(friendly)~="boolean" then
      self.menuReason="대상 정보를 확인할 수 없습니다.";return false
    end
    if not own and player and friendly then unit="target" end
  end
  button:SetAttribute("unit",unit);button:SetAttribute("*type2","togglemenu")
  self.menuReason=nil;return true
end

function P:OpenLootSettings()
  local tools=M.partyTools;local loot=tools and tools.loot
  if not loot then M:Message("전리품 설정 기능을 사용할 수 없습니다.");return end
  local grouped,raid=call(IsInGroup),call(IsInRaid)
  if type(grouped)~="boolean" or type(raid)~="boolean" or raid and not grouped then
    M:Message("파티 상태를 확인할 수 없습니다.");return
  end
  local ok,why
  if grouped and not raid then ok,why=loot:Open(true) else ok,why=loot:Preview() end
  if not ok and why then M:Message(why) end
end

function P:Click(button,mouseButton)
  if not self:GetDB().enabled or K.PositionEditor.active or button.positionMoving then return end
  if mouseButton=="RightButton" then
    if call(InCombatLockdown)~=false then M:Message("전투 종료 후 우클릭 메뉴를 열어 주세요.")
    elseif not self.secureMenu then M:Message("이 환경에서 기본 메뉴의 보안 연결을 사용할 수 없습니다.")
    elseif self.menuReason then M:Message(self.menuReason) end
    return
  end
  if mouseButton=="MiddleButton" then self:OpenLootSettings();return end
  if mouseButton~="LeftButton" or button.altPress or call(IsAltKeyDown)==true or self.leaveRequest then return end
  local mode,channel,category,canInvite=self:ReadMode()
  if mode~=button.mode or channel~=button.channel or canInvite~=button.canInvite then self:Refresh();return end
  local leaving=call(IsShiftKeyDown)==true
  local greetWithoutTarget=channel and chat:GetDB().chatAutoGreeting==true and call(UnitExists,"target")==false
  if not leaving and canInvite and not greetWithoutTarget then self:InviteTarget(mode=="solo");return end
  if not channel then return end
  local leave=C_PartyInfo and C_PartyInfo.LeaveParty
  if leaving and type(leave)~="function" then M:Message("파티 탈퇴 API를 사용할 수 없습니다.");return end
  local message=self:GetMessage(leaving and "farewell" or "greeting")
  if not leaving and message=="" then return end
  -- Submit chat on the click. The leave ticket only applies to this group.
  if message~="" then
    local status=chat:SendGroupMessage(message,channel,not leaving and "manual" or nil)
    if status=="ok" then K.UsageDiagnostics:Emit("feature.party.chat_request","request","click");if not leaving then K.UsageDiagnostics:Emit("feature.party.execute","request","click") end end
    if status=="duplicate" then M:Message("현재 그룹원에게 같은 인사를 이미 요청했습니다.");return end
    if status=="recent" then return end
    if status~="ok" then
      if status=="restricted" and chat:OpenGroupDraft(message,channel) then
        K.UsageDiagnostics:Emit("feature.party.draft","draft","click")
        M:Message(leaving and "작별 인사를 채팅창에 입력했습니다. 직접 전송한 뒤 그룹을 나가 주세요." or "인사를 채팅창에 입력했습니다. Enter로 전송하세요.")
      else
        M:Message(leaving and "작별 인사를 요청할 수 없어 그룹에 남았습니다." or "인사를 전송할 수 없습니다.")
      end
      return
    end
  end
  if leaving then self:LeaveAfterFarewell(channel,category,message~="") end
end

function P:Refresh()
  local button=self.button
  if not button then return end
  local config=self:GetDB()
  local mode,channel,_,canInvite=self:ReadMode()
  if self.leaveRequest and call(IsInGroup,self.leaveRequest.category)==false then self.leaveRequest=nil end
  if button.mode~=mode then
    if icons[mode] then button.icon:SetTexture(icons[mode]) end
  end
  button.mode,button.channel,button.canInvite=mode,channel,canInvite
  if (not config.enabled or not mode) and call(InCombatLockdown)==false then K.PositionStore:FinishFrameDrag(button) end
  -- Metadata/art may refresh in combat; protected geometry/visibility may not.
  if call(InCombatLockdown)~=false then self.layoutPending=true;return end
  if self.pendingDragStop then button:StopMovingOrSizing();button.positionMoving=nil;self.pendingDragStop=nil end
  if button.positionMoving then self.layoutPending=true;return end
  local size,alpha=self:Appearance();local point=config.position;local previous=self.placement
  if self.layoutPending or not previous or previous.size~=size or previous.alpha~=alpha
    or previous.point~=point.point or previous.relativePoint~=point.relativePoint or previous.x~=point.x or previous.y~=point.y then
    button:SetSize(size*68/70,size);button:SetAlpha(alpha);self:ApplyPosition()
    self.placement={size=size,alpha=alpha,point=point.point,relativePoint=point.relativePoint,x=point.x,y=point.y}
  end
  self.layoutPending=nil
  local shown=config.enabled and mode~=nil
  if button:IsShown()~=shown then button:SetShown(shown) end
  if GameTooltip:IsOwned(button) then
    if button:IsShown() then self:Tooltip(button) else GameTooltip:Hide() end
  end
end

function P:Tooltip(button)
  GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
  if not button.channel then
    GameTooltip:SetText("파티 초대")
  else
    GameTooltip:SetText(labels[button.channel] or "파티")
  end
  if not button.channel then
    GameTooltip:AddLine("좌클릭 · 대상이 없으면 일반 대화로 초대 요청",1,1,1,true)
    GameTooltip:AddLine("파티 소속 아군 대상 · 파티 참여 요청",1,1,1,true)
    GameTooltip:AddLine("그룹 없는 아군 대상 · 파티 초대",1,1,1,true)
  else
    local action=button.canInvite and (chat:GetDB().chatAutoGreeting==true
      and "좌클릭 · 우호 대상 초대 / 대상 없으면 인사 (반복 가능)" or "좌클릭 · 선택한 우호 플레이어 초대")
      or "좌클릭 · 인사 (반복 가능)"
    GameTooltip:AddLine(action,1,1,1,true)
  end
  if button.channel then GameTooltip:AddLine("Shift+좌클릭 · 작별 인사 후 탈퇴",1,1,1,true) end
  GameTooltip:AddLine(call(InCombatLockdown)==false and "우클릭 · 선택한 아군 또는 내 파티 메뉴" or "우클릭 메뉴 · 전투 종료 후 사용",1,1,1,true)
  GameTooltip:AddLine("휠 클릭 · 파티: 전리품 설정 / 파티 외: 미리보기",1,1,1,true)
  GameTooltip:AddLine("Alt+드래그 · 위치 이동",1,1,1,true)
  GameTooltip:Show()
end

function P:ApplyPosition()
  if call(InCombatLockdown)~=false then self.layoutPending=true;return end
  if self.button and not self.button.positionMoving then PU.ApplyPoint(self.button,self:GetDB().position) end
end

function P:ResetPosition()
  K.ReplaceProfileValue(self:GetDB().position,default.position)
  self:ApplyPosition()
end

function P:AddPositionTarget(list)
  local config=self:GetDB()
  if not config.enabled or not self.button then return end
  local icon=icons[self.button.mode] or icons.solo
  local size,alpha=self:Appearance()
  local target=PU:Add(list,"partyButton","generalConvenience","파티 버튼",self.button,PU:PointWriter(config.position),nil,
    function() self:ApplyPosition() end,
    {sample="파티 버튼",settingsRoute={module="convenienceParty",section="파티 버튼"},
      art={{texture=icon,width=size*68/70,height=size,texCoord=coords,alpha=alpha}}})
  if target then PU:ConfigureResets({target},function(t,point) point(t,function() return self:GetDB().position end,default.position) end) end
end

function P:EnsureEvents()
  if self.events then return end
  local events=CreateFrame("Frame");self.events=events
  for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","GROUP_ROSTER_UPDATE","GROUP_JOINED","GROUP_LEFT","PARTY_LEADER_CHANGED",
      "PLAYER_TARGET_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
    pcall(events.RegisterEvent,events,event)
  end
  events:SetScript("OnEvent",function(_,event,category)
    local leave=self.leaveRequest
    if leave and (event=="PLAYER_LEAVING_WORLD" or (event=="GROUP_LEFT" or event=="GROUP_JOINED")
      and (not K.IsPublicNumber(category) or category==leave.category)) then self.leaveRequest=nil end
    if event=="PLAYER_REGEN_DISABLED" and self.button and self.button.positionMoving then self.pendingDragStop=true end
    if not self.button then self:Configure() else self:Refresh() end
    if not self.updateQueued and C_Timer and type(C_Timer.After)=="function" then
      self.updateQueued=true
      C_Timer.After(0,function() self.updateQueued=nil;self:Refresh() end)
    end
  end)
end

function P:Configure()
  self:EnsureEvents()
  if not self.button then
    if call(InCombatLockdown)~=false then self.layoutPending=true;return end
    local supported=type(RegisterStateDriver)=="function"
    local button=CreateFrame("Button",nil,UIParent,supported and "SecureActionButtonTemplate,SecureHandlerStateTemplate" or nil)
    self.button=button
    button:SetMovable(true);button:SetClampedToScreen(true)
    button.icon=button:CreateTexture(nil,"ARTWORK");button.icon:SetAllPoints();button.icon:SetTexCoord(unpack(coords))
    local highlight=button:CreateTexture(nil,"HIGHLIGHT");highlight:SetAllPoints();highlight:SetColorTexture(1,.82,0,.12)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp");button:RegisterForDrag("LeftButton")
    if supported then
      button:SetAttribute("useOnKeyDown",false)
      button:SetAttribute("_onstate-khqolcombat",[[
        if newstate == "combat" then self:SetAttribute("*type2",nil) end
      ]])
      self.secureMenu=pcall(RegisterStateDriver,button,"khqolcombat","[combat] combat; idle")
      button:SetScript("PreClick",function(frame,key)
        if key=="RightButton" and call(InCombatLockdown)==false then P:OpenPartyMenu(frame) end
      end)
      -- Keep the template's secure click script intact. This hook owns only
      -- ordinary addon actions and notices after the native action has run.
      button:HookScript("OnClick",function(frame,key) P:Click(frame,key) end)
    else
      self.secureMenu=false;button:SetScript("OnClick",function(frame,key) P:Click(frame,key) end)
    end
    button:SetScript("OnMouseDown",function(frame,key) if key=="LeftButton" then frame.altPress=call(IsAltKeyDown)==true end end)
    button:SetScript("OnDragStart",function(frame)
      if call(InCombatLockdown)~=false or not frame.altPress or K.PositionEditor.active or not self:GetDB().enabled then return end
      frame.positionMoving=true;frame:StartMoving()
    end)
    button:SetScript("OnDragStop",function(frame)
      if not frame.positionMoving then return end
      if call(InCombatLockdown)~=false then self.pendingDragStop=true;return end
      frame.positionMoving=nil
      local store=K.PositionStore
      if store:Point(frame,self:GetDB().position) then store:Committed(function() self:ApplyPosition() end)
      else self:ApplyPosition() end
      self:Refresh()
    end)
    button:SetScript("OnEnter",function(frame) self:Tooltip(frame) end)
    button:SetScript("OnLeave",function(frame) if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end end)
  end
  if not self:GetDB().enabled then self.leaveRequest=nil end
  self:Refresh()
end
