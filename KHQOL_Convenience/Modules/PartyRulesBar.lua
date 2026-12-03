local K=_G.KHQOL
local A=K.modules.chatAutomation;local P=A.partyRules
local call=K.PublicCall;local PU=K.PositionUtils
local media="Interface\\AddOns\\KHQOL_Convenience\\Media\\PartyRules\\"
function P:BarConfig()
  local data=self:Data(true);if not data then return end
  if type(data.bar)~="table" then data.bar={} end
  local c=data.bar
  if c.locked==nil then c.locked=true end
  if c.outsideGroup==nil then c.outsideGroup=false end
  if c.layout~="vertical" and c.layout~="horizontal" then c.layout="horizontal" end
  if not K.IsPublicNumber(c.size) then c.size=40 end
  c.size=math.max(24,math.min(64,math.floor(c.size)))
  if type(c.position)~="table" then c.position={point="CENTER",relativePoint="CENTER",x=180,y=-210} end
  return c
end
function P:OpenSettings(id)
  if K.PositionEditor.active then return false end
  if id and self:Find(id) then self:Select(id) end
  local route={module="convenienceParty",section="파티 굴림 규칙"}
  K.UI.SettingsNavigation:Open(route)
  -- Collapse sibling sections on this actual page, not similarly named routes
  -- or saved module settings. One-option sections must also be foldable here.
  local parent=self.settingsPanel
  for _=1,64 do
    if not parent or parent==UIParent then break end
    if parent.generalSections then
      for _,section in ipairs(parent.generalSections) do
        section.focusFoldable=true
        K.UI.disclosureStates[section.group.id]=section.extraSettings==self.settingsPanel
        section.group:Refresh()
      end
      break
    end
    parent=parent:GetParent()
  end
  if self.settingsPanel and self.settingsPanel.RevealPreset then self.settingsPanel:RevealPreset(id) end
  return true
end
function P:FinishBarDrag()
  local d=self.barDrag;if not d then return end
  self.barDrag=nil;self.bar:StopMovingOrSizing()
  if d.owner==A:GetCharacterData() and d.generation==K.profileGeneration and d.config==self:BarConfig() then
    if K.PositionStore:Point(self.bar,d.config.position) then K.PositionStore:Committed() end
  end
  self:RefreshBar()
end
function P:StartBarDrag(button)
  local c=self:BarConfig()
  if not c or c.locked or call(InCombatLockdown)~=false or K.PositionEditor.active then return end
  self.barDrag={owner=A:GetCharacterData(),config=c,generation=K.profileGeneration}
  button.suppressRuleClick=true;self.bar:StartMoving()
end
function P:RefreshBar()
  if not self.bar or not K.db then return end
  local config=self:BarConfig();local data=self:Data()
  if self.barDrag and (self.barDrag.owner~=A:GetCharacterData() or self.barDrag.generation~=K.profileGeneration or config.locked) then
    self:FinishBarDrag();return
  end
  local group=A:ReadGroup()
  local groupedLeader=(group=="party" or group=="raid") and call(UnitIsGroupLeader,"player",LE_PARTY_CATEGORY_HOME or 1)==true
  local normal=groupedLeader or config.outsideGroup==true
  local preview=config.locked==false and self.settingsPanel and self.settingsPanel:IsVisible()
  self.bar.preview=preview and true or false
  self.bar:SetFrameStrata(preview and "TOOLTIP" or "MEDIUM")
  local visible=(normal or preview) and not K.PositionEditor.active and self.inWorld~=false
  local n=math.min(5,#(data and data.entries or {}));local size=config.size
  local slots=math.max(1,n+(n<5 and 1 or 0));local vertical=config.layout=="vertical"
  self.bar:SetSize(vertical and size or slots*(size+6)-6,vertical and slots*(size+6)-6 or size)
  if not self.barDrag then PU.ApplyPoint(self.bar,config.position) end
  for index,button in ipairs(self.barButtons) do
    local entry=data and data.entries[index]
    local add=index==n+1 and n<5
    local shown=index<=n or add
    button.ruleID=entry and entry.id or nil;button.addRule=add;button.owner=A:GetCharacterData();button.generation=K.profileGeneration
    button:SetSize(size,size);button:ClearAllPoints();button:SetPoint("TOPLEFT",vertical and 0 or (index-1)*(size+6),vertical and -(index-1)*(size+6) or 0)
    button.icon:SetTexture(shown and media..(add and "preset-plus.tga" or "preset-"..index..".tga") or nil)
    button:SetShown(shown)
  end
  self.bar:SetShown(visible==true)
end
function P:InitializeBar()
  if self.bar then self:RefreshBar();return end
  local bar=CreateFrame("Frame","KHQOLPartyRulesBar",UIParent);self.bar=bar;self.barButtons={}
  bar:SetFrameStrata("MEDIUM");bar:SetMovable(true);bar:SetClampedToScreen(true);bar:EnableMouse(false)
  for index=1,6 do
    local button=CreateFrame("Button",nil,bar);self.barButtons[index]=button
    button:RegisterForClicks("LeftButtonUp","RightButtonUp");button:RegisterForDrag("LeftButton")
    button.icon=button:CreateTexture(nil,"ARTWORK");button.icon:SetAllPoints()
    button:SetScript("OnMouseDown",function(f) f.suppressRuleClick=nil end)
    button:SetScript("OnDragStart",function(f) P:StartBarDrag(f) end)
    button:SetScript("OnDragStop",function() P:FinishBarDrag() end)
    button:SetScript("OnClick",function(f,key)
      if f.suppressRuleClick then f.suppressRuleClick=nil;return end
      if P.barDrag or f.owner~=A:GetCharacterData() or f.generation~=K.profileGeneration then return end
      local group=A:ReadGroup();local c=P:BarConfig()
      local allowed=(group=="party" or group=="raid") and call(UnitIsGroupLeader,"player",LE_PARTY_CATEGORY_HOME or 1)==true
        or c.outsideGroup==true or P.bar.preview
      if not allowed then P:RefreshBar();return end
      if f.addRule then P:OpenSettings();return end
      if key=="RightButton" then P:OpenSettings(f.ruleID)
      elseif key=="LeftButton" and not P.bar.preview then P:Output(f.ruleID) end
    end)
    button:SetScript("OnEnter",function(f)
      GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
      if f.addRule then
        GameTooltip:SetText("프리셋 추가")
        GameTooltip:AddLine("클릭 시, 이동",1,1,1,true)
      else
        local entry=P:Find(f.ruleID)
        GameTooltip:SetText(entry and entry.name or "저장한 프리셋")
        GameTooltip:AddLine("- 좌클릭: 메시지 전송",1,1,1,true)
        GameTooltip:AddLine("- 우클릭: 프리셋 편집",1,1,1,true)
      end
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function(f) if GameTooltip:IsOwned(f) then GameTooltip:Hide() end end)
  end
  local events=CreateFrame("Frame");self.barEvents=events
  for _,event in ipairs({"GROUP_ROSTER_UPDATE","PARTY_LEADER_CHANGED","GROUP_JOINED","GROUP_LEFT","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD"}) do pcall(events.RegisterEvent,events,event) end
  events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_ENTERING_WORLD" then P.inWorld=true elseif event=="PLAYER_LEAVING_WORLD" then P.inWorld=false end
    P:RefreshBar()
  end)
  for _,method in ipairs({"Enter","Finish"}) do hooksecurefunc(K.PositionEditor,method,function() P:FinishBarDrag();P:RefreshBar() end) end
  self:RefreshBar()
end
function P:AddBarPositionTarget(list)
  local c=self:BarConfig();if not self.bar or not c then return end
  PU:Add(list,"partyRulesBar","generalConvenience","파티 굴림 규칙",self.bar,PU:PointWriter(c.position),PU:Lock(c),function() self:RefreshBar() end,
    {sample="파티 굴림 규칙",settingsRoute={module="convenienceParty",section="파티 굴림 규칙"},
      art={{texture=media.."preset-1.tga",width=c.size,height=c.size}}})
end
