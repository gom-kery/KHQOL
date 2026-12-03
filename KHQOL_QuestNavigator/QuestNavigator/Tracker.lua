local _, KHQOL = ...
KHQOL = assert(_G.KHQOL, "Install and enable the KHQOL core addon.")
local QN=KHQOL.modules.questNavigator
local N,UI=KHQOL.Navigation,KHQOL.NavigationUI
local read=KHQOL.PublicCall
-- Quest-list presentation is independent of the navigation/watch cache below.
-- Verified against Gethe/wow-ui-source forever 15666a6 (1.60.1.70245).
local trackerDefaults={groupByRegion=true,collapsibleRegions=true,showDungeonTag=true,
  showEliteTag=true,collapsedRegions={},contentWidth=0,autoRegion=false,autoRegionDelay=10}
local function inCombat() return QN.IsTrue(QN.Call(InCombatLockdown)) end
QN.trackerDefaults = trackerDefaults
-- The endpoint 5 is a deliberate exception; all other choices are even seconds.
function QN:NormalizeRegionDelay(value)
  if not QN.IsNumber(value) then return 10 end
  value=math.max(5,math.min(30,value))
  if value<5.5 then return 5 end
  return math.max(6,math.min(30,math.floor(value/2+.5)*2))
end
function QN:AutoRegionEnabled()
  local t=self:GetTrackerDB()
  return self.trackerEnabled and KHQOL:GetEnabled("questNavigator") and t.groupByRegion and t.collapsibleRegions and t.autoRegion
end
function QN:CancelRegionReservation()
  local pending=self.regionReservation
  if pending and pending.timer and pending.timer.Cancel then pending.timer:Cancel() end
  self.regionReservation=nil
end
function QN:ResetAutoRegion()
  local check=self.regionArrivalCheck
  if check and check.timer and check.timer.Cancel then check.timer:Cancel() end
  self.regionArrivalCheck=nil
  self:CancelRegionReservation(); self.autoRegionState=nil; self.regionFocus=nil
end
function QN:CheckRegionAfterControlChange()
  if not self:AutoRegionEnabled() or self.regionArrivalCheck then return end
  if not C_Timer or not C_Timer.NewTimer then return end
  local check={generation=self.trackerGeneration,profile=KHQOL.profileGeneration}
  self.regionArrivalCheck=check
  -- One deferred check per event burst, not a flight-status polling loop.
  check.timer=C_Timer.NewTimer(.1,function()
    if self.regionArrivalCheck~=check then return end
    self.regionArrivalCheck=nil
    if check.generation~=self.trackerGeneration or check.profile~=KHQOL.profileGeneration then return end
    self:UpdateAutoRegion()
  end)
end
function QN:PlayerTrackerRegion()
  local instance,instanceType=QN.Call(IsInInstance)
  if QN.IsTrue(instance) then
    if not QN.IsText(instanceType) or (instanceType~="party" and instanceType~="raid") then return end
    local name,kind,id=QN.Call(function()
      if type(GetInstanceInfo)~="function" then return end
      local name,kind,_,_,_,_,_,id=GetInstanceInfo()
      return name,kind,id
    end)
    if QN.IsText(name) and name~="" and QN.IsText(kind) and kind==instanceType and QN.IsID(id) then
      return "instance:"..id,name,"dungeon"
    end
    return
  end
  if type(IsInInstance)=="function" and not QN.IsFalse(instance) then return end
  local id=QN.Call(C_Map and C_Map.GetBestMapForUnit,"player")
  local zoneType=Enum and Enum.UIMapType and Enum.UIMapType.Zone
  if not QN.IsNumber(zoneType) then return end
  local seen={}
  for _=1,12 do
    if not QN.IsID(id) or seen[id] then return end
    seen[id]=true
    local info=QN.Call(C_Map and C_Map.GetMapInfo,id)
    if not QN.IsTable(info) then return end
    local kind,parent,name=QN.Call(function() return info.mapType,info.parentMapID,info.name end)
    if not QN.IsNumber(kind) then return end
    -- A city can use a Dungeon map layout without being an instance.
    local city=QN.IsTrue(QN.Call(C_Map and C_Map.IsCityMap,id))
    local flags=QN.Call(function() return info.flags end)
    local cityFlag=Enum.UIMapFlag and Enum.UIMapFlag.IsCityMap
    if not city and QN.IsNumber(flags) and QN.IsNumber(cityFlag) and cityFlag>0 then
      city=flags%(cityFlag*2)>=cityFlag
    end
    if city then
      if QN.IsText(name) and name~="" then return id,name,"zone" end
      return
    end
    if kind==zoneType then
      if QN.IsText(name) and name~="" then return id,name,"zone" end
      return
    end
    -- Non-city dungeon layouts are not geographical quest-log headers.
    if Enum.UIMapType.Dungeon and kind==Enum.UIMapType.Dungeon then return end
    id=parent
  end
end
function QN:TrackerTaxiState()
  if type(UnitOnTaxi)~="function" then return false end -- dwell-only fallback
  local value=QN.Call(UnitOnTaxi,"player")
  if QN.IsTrue(value) then return true elseif QN.IsFalse(value) then return false end
end
function QN:TrackerEditing()
  if self.trackerNativeEditing then return true end
  if EditModeManagerFrame and type(EditModeManagerFrame.IsEditModeActive)=="function" then
    -- Native IsEditModeActive returns its uninitialized field (nil) before
    -- first entry. A successful nil is inactive; an API failure is unknown.
    local status,value=KHQOL.ReadPublicAPI(EditModeManagerFrame.IsEditModeActive,EditModeManagerFrame)
    if status~="ok" or (value~=nil and not QN.IsFalse(value)) then return true end
  end
  return false
end
function QN:TrackerRegionCollapsed(key)
  local t=self.trackerDB or self:GetTrackerDB()
  if not t.groupByRegion or not t.collapsibleRegions then return false end
  local state=self.autoRegionState
  if self:AutoRegionEnabled() and state and state.display and state.display[key]~=nil then return state.display[key] end
  return t.collapsedRegions[key]==true
end
function QN:ToggleTrackerRegion(key)
  local collapsed=not self:TrackerRegionCollapsed(key)
  self.trackerDB.collapsedRegions[key]=collapsed
  local state=self.autoRegionState
  if state then
    self:CancelRegionReservation(); state.manual=true; self.regionFocus=nil
    if state.display then state.display[key]=collapsed end
  end
  self:RequestTrackerLayout()
end
function QN:TryApplyAutoRegion()
  self:TryFocusRegionQuest()
  local pending=self.regionReservation; if not pending or not pending.elapsed then return end
  if not self:AutoRegionEnabled() or pending.generation~=self.trackerGeneration or pending.profile~=KHQOL.profileGeneration then self:CancelRegionReservation(); return end
  local id,name,kind=self:PlayerTrackerRegion(); local taxi=self:TrackerTaxiState()
  if taxi~=false then self:CancelRegionReservation(); if self.autoRegionState then self.autoRegionState.taxi=true end; return end
  if id~=pending.zone or name~=pending.name or kind~=pending.kind then self:CancelRegionReservation(); return end
  if inCombat() or self:TrackerEditing() then return end
  local ok,groups=pcall(function()
    local watches,ready=self:CollectTrackerWatches()
    if ready==false then return end
    return self:BuildTrackerGroups(watches)
  end)
  if not ok or not QN.IsTable(groups) then return end -- API not ready: retry only on an existing event
  local match
  for _,group in ipairs(groups) do
    if group.name==name and group.key=="header:"..name then
      if match then self:CancelRegionReservation(); self.autoRegionState.done=true; return end
      match=group.key
    end
  end
  self:CancelRegionReservation(); local state=self.autoRegionState; state.done=true
  if not match and kind=="dungeon" then return end -- Unknown dungeon header: do not guess by quest tags.
  local display={}
  for _,group in ipairs(groups) do display[group.key]=group.key~=match end
  state.display=display; state.selected=match;state.appliedZone=id;state.appliedName=name
  self:RequestTrackerLayout()
  if match and self.db.autoTrack then
    self.regionFocus={zone=id,name=name,region=match,generation=pending.generation,
      profile=pending.profile,selection=pending.selection}
    self:TryFocusRegionQuest()
  end
end
function QN:UpdateAutoRegion(restart)
  if not self:AutoRegionEnabled() then self:ResetAutoRegion(); return end
  local state=self.autoRegionState or {}; self.autoRegionState=state
  local taxi=self:TrackerTaxiState()
  if taxi~=false then
    self:CancelRegionReservation(); self.regionFocus=nil; state.taxi=true; return
  end
  if state.taxi then state.zone=nil; state.manual=nil; state.done=nil; state.taxi=nil end
  local id,name,kind=self:PlayerTrackerRegion()
  if not id then self:CancelRegionReservation(); return end
  if state.zone==id and not restart and (self.regionReservation or state.manual or state.done) then self:TryApplyAutoRegion(); return end
  if state.zone~=id then state.manual=false; state.done=false;self.regionFocus=nil end
  if state.manual or state.done then return end
  self:CancelRegionReservation(); state.zone=id; state.name=name
  local pending={zone=id,name=name,kind=kind,generation=self.trackerGeneration,profile=KHQOL.profileGeneration,
    selection=self.regionSelectionGeneration or 0}
  self.regionReservation=pending
  local function expired()
    if self.regionReservation~=pending then return end
    pending.timer=nil; pending.elapsed=true; self:TryApplyAutoRegion()
  end
  local delay=self:GetTrackerDB().autoRegionDelay
  if C_Timer and C_Timer.NewTimer then pending.timer=C_Timer.NewTimer(delay,expired)
  elseif C_Timer and C_Timer.After then C_Timer.After(delay,expired)
  else self.regionReservation=nil end
end
function QN:AutoRegionOptionsChanged(key)
  if key=="autoRegionDelay" then
    local state=self.autoRegionState
    if self.regionReservation and state and not state.manual and not state.done then self:UpdateAutoRegion(true) end
  else self:UpdateAutoRegion() end
  self:RequestTrackerLayout()
end
function QN:GetTrackerDB()
  local db=self:GetDB()
  if type(db.questTracker)~="table" then db.questTracker={} end
  local t=db.questTracker
  KHQOL.MergeDefaults(t,trackerDefaults,"types")
  local _,nativeSize=QN.Call(ObjectiveTrackerLineFont and ObjectiveTrackerLineFont.GetFont,ObjectiveTrackerLineFont)
  if not QN.IsNumber(t.fontSize) then t.fontSize=QN.IsNumber(nativeSize) and nativeSize or 12 end
  t.fontSize=math.max(10,math.min(20,t.fontSize))
  if not QN.IsNumber(t.contentWidth) or (t.contentWidth~=0 and (t.contentWidth<200 or t.contentWidth>500)) then t.contentWidth=0 end
  t.autoRegionDelay=self:NormalizeRegionDelay(t.autoRegionDelay)
  self.trackerDB=t; return t
end
function QN:GetTrackerWidth()
  local t=self.trackerDB or self:GetTrackerDB()
  if t.contentWidth>0 then return t.contentWidth end
  local m=self.objectiveModule
  local width=read(m and m.GetWidth,m)
  if QN.IsNumber(width) and width>0 then
    -- Read the running client's default without changing the saved zero/default sentinel.
    local offset=QN.IsNumber(m.blockOffsetX) and m.blockOffsetX or 20
    return math.max(200,math.min(500,math.floor(width-offset+.5)))
  end
  return 235 -- UI-only fallback before the load-on-demand Blizzard tracker exists.
end
function QN:GetTrackerQuestInfo(id,order)
  local api=C_QuestLog
  local index=QN.Call(api and api.GetLogIndexForQuestID,id)
  local info=QN.IsID(index) and QN.Call(api and api.GetInfo,index)
  if not QN.IsTable(info) then info={} end
  local headerIndex=QN.Call(api and api.GetHeaderIndexForQuest,id)
  local header=QN.IsID(headerIndex) and QN.Call(api and api.GetInfo,headerIndex)
  local name,key,regionOrder="기타","fallback:other",math.huge
  if QN.IsTable(header) and QN.IsTrue(header.isHeader) and QN.IsText(header.title) and header.title~="" then
    name=header.title; key="header:"..name; regionOrder=headerIndex
  end
  -- QuestInfo has no persistent header ID. Never persist the mutable row index.
  local level=info.difficultyLevel
  if not QN.IsNumber(level) or level<=0 then level=QN.Call(api and api.GetQuestDifficultyLevel,id) end
  if not QN.IsNumber(level) or level<=0 then level=info.level end
  if not QN.IsNumber(level) or level<=0 then level=nil end
  local tag=QN.Call(api and api.GetQuestTagInfo,id)
  local tags=Enum and Enum.QuestTag
  local dungeon=QN.IsTable(tag) and tags and QN.IsNumber(tag.tagID) and
    ((tags.Dungeon and tag.tagID==tags.Dungeon) or (tags.Heroic and tag.tagID==tags.Heroic)) or false
  return {id=id,order=order,level=level,region=name,regionKey=key,regionOrder=regionOrder,
    dungeon=dungeon,elite=QN.IsTrue(QN.Call(api and api.IsEliteQuest,id))}
end
function QN:GetTrackerTag(info)
  local t=self.trackerDB
  -- Dungeon classification always wins, even if its display option is disabled.
  if info.dungeon then return t.showDungeonTag and "D" or nil end
  if info.elite and t.showEliteTag then return "★" end
end
function QN:BuildTrackerGroups(infos)
  local groups,lookup,data={},{},{}
  for _,watch in ipairs(infos) do
    local id=watch.id
    watch={id=watch.id,index=watch.index,logIndex=watch.logIndex,title=watch.title} -- Own copy; never decorate shared watch data.
    local info=self:GetTrackerQuestInfo(id,watch.index)
    watch.khqolInfo=info; data[id]=info
    local key=self.trackerDB.groupByRegion and info.regionKey or "all"
    local group=lookup[key]
    if not group then
      group={key=key,name=info.region,order=info.regionOrder,watches={}}
      groups[#groups+1]=group; lookup[key]=group
    end
    group.order=math.min(group.order,info.regionOrder)
    group.watches[#group.watches+1]=watch
  end
  table.sort(groups,function(a,b)
    if a.order~=b.order then return a.order<b.order end
    return a.watches[1].index<b.watches[1].index
  end)
  for _,group in ipairs(groups) do
    table.sort(group.watches,function(a,b)
      local x,y=a.khqolInfo,b.khqolInfo
      if (x.level or math.huge)~=(y.level or math.huge) then return (x.level or math.huge)<(y.level or math.huge) end
      return x.order<y.order
    end)
    group.collapsed=self.trackerDB.groupByRegion and self.trackerDB.collapsibleRegions and
      self:TrackerRegionCollapsed(group.key) or false
  end
  self.trackerGroups,self.trackerQuestData=groups,data
  return groups
end
-- Addon-owned presentation. Never run a native tracker update from addon code,
-- replace its methods, mark its container dirty, or modify its watch/cache tables.
local function font(fs,size)
  local path,_,flags=ObjectiveTrackerLineFont:GetFont()
  fs:SetFont(path,size,flags); fs:SetWordWrap(true); fs:SetMaxLines(0)
end
function QN:CollectTrackerWatches()
  local api=C_QuestLog; local result={};local ready=true
  local count=read(api.GetNumQuestWatches)
  if not QN.IsNumber(count) or count<0 or count>1000 or count%1~=0 then return result,false end
  for i=1,count do
    local id=read(api.GetQuestIDForQuestWatchIndex,i)
    if QN.IsID(id) then
      local index=read(api.GetLogIndexForQuestID,id)
      local info=QN.IsID(index) and read(api.GetInfo,index)
      if not QN.IsTable(info) then ready=false end
      local classification=read(C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification,id)
      local campaign=Enum and Enum.QuestClassification and Enum.QuestClassification.Campaign
      -- The campaign/task/bounty sections remain native, rather than duplicated here.
      if QN.IsTable(info) and not QN.IsTrue(info.isHeader)
        and not QN.IsTrue(info.isTask) and not QN.IsTrue(info.isBounty)
        and not QN.IsTrue(read(api.IsQuestDisabledForSession,id))
        and not (campaign and QN.IsNumber(classification) and classification==campaign) then
        result[#result+1]={id=id,index=i,logIndex=index,title=info.title}
      end
    else ready=false end
  end
  return result,ready
end
function QN:TrackerQuestClick(button,mouseButton)
  local id=button.questID
  if not self.trackerEnabled or not QN.IsID(id) then return end
  if ChatFrameUtil and ChatFrameUtil.TryInsertQuestLinkForQuestID(id) then return end
  if mouseButton=="RightButton" and MenuUtil and MenuUtil.CreateContextMenu then
    MenuUtil.CreateContextMenu(button,function(_,menu)
      menu:CreateTitle(C_QuestLog.GetTitleForQuestID(id) or "퀘스트")
      local selected=C_SuperTrack.GetSuperTrackedQuestID()==id
      menu:CreateButton(selected and (STOP_SUPER_TRACK_QUEST or "안내 중지") or (SUPER_TRACK_QUEST or "길 안내"),function()
        local usageBefore=KHQOL.UsageDiagnostics:Listening() and self:GetTrackedQuest()
        C_SuperTrack.SetSuperTrackedQuestID(selected and 0 or id)
        if KHQOL.UsageDiagnostics:Listening() and usageBefore~=self:GetTrackedQuest() then KHQOL.UsageDiagnostics:Emit("feature.quest.manual","change","click",nil,true) end
      end)
      menu:CreateButton(OBJECTIVES_VIEW_IN_QUESTLOG or "퀘스트 보기",function() QuestMapFrame_OpenToQuestDetails(id) end)
      if not QuestUtil or not QuestUtil.CanRemoveQuestWatch or QuestUtil.CanRemoveQuestWatch() then
        menu:CreateButton(OBJECTIVES_STOP_TRACKING or "추적 해제",function() C_QuestLog.RemoveQuestWatch(id) end)
      end
      if C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id) and IsInGroup() then
        menu:CreateButton(SHARE_QUEST or "공유",function() QuestUtil.ShareQuest(id) end)
      end
      if QuestMapQuestOptions_AbandonQuest then
        menu:CreateButton(ABANDON_QUEST_ABBREV or "포기",function() QuestMapQuestOptions_AbandonQuest(id) end)
      end
    end)
  elseif IsModifiedClick and IsModifiedClick("QUESTWATCHTOGGLE") then
    if not QuestUtil or not QuestUtil.CanRemoveQuestWatch or QuestUtil.CanRemoveQuestWatch() then C_QuestLog.RemoveQuestWatch(id) end
  elseif button.popupType=="OFFER" and ShowQuestOffer then ShowQuestOffer(id)
  elseif button.popupType=="COMPLETE" and ShowQuestComplete then ShowQuestComplete(id)
  else
    local index=C_QuestLog.GetLogIndexForQuestID(id)
    local info=QN.IsID(index) and C_QuestLog.GetInfo(index)
    if QN.IsTable(info) and QN.IsTrue(info.isAutoComplete) and C_QuestLog.IsComplete(id) and ShowQuestComplete then ShowQuestComplete(id)
    elseif QuestMapFrame_OpenToQuestDetails then QuestMapFrame_OpenToQuestDetails(id) end
  end
end
function QN:CreateTrackerRow(index)
  local row=self.trackerRows[index]
  if row then return row end
  row=CreateFrame("Frame",nil,self.trackerScrollChild)
  row.Title=CreateFrame("Button",nil,row)
  row.Title.Text=row.Title:CreateFontString(nil,"OVERLAY","ObjectiveTrackerLineFont")
  row.Title.Text:SetAllPoints(); row.Title.Text:SetJustifyH("LEFT")
  row.Title:RegisterForClicks("LeftButtonUp","RightButtonUp")
  row.Title:SetScript("OnClick",function(button,mouseButton)
    if button.regionKey then
      if self.trackerEnabled and self.trackerDB.collapsibleRegions then
        local key=button.regionKey
        self:ToggleTrackerRegion(key)
      end
    else self:TrackerQuestClick(button,mouseButton) end
  end)
  row.lines={}; row.bars={}; self.trackerRows[index]=row
  return row
end
function QN:UpdateTrackerStatus(row,id,complete,popupType)
  -- Own presentation only: never acquire a native POI/pin or register it with
  -- Blizzard's shared POI owner/highlight manager.
  if popupType=="OFFER" then return end
  local button=row.Status
  if not button then
    button=CreateFrame("Button",nil,row)
    button:SetSize(20,20); button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button.Background=button:CreateTexture(nil,"BACKGROUND")
    button.Background:SetPoint("CENTER"); button.Background:SetSize(32,32)
    button.Icon=button:CreateTexture(nil,"ARTWORK"); button.Icon:SetPoint("CENTER")
    local highlight=button:CreateTexture(nil,"HIGHLIGHT")
    highlight:SetAtlas("UI-QuestPoi-InnerGlow"); highlight:SetPoint("CENTER"); highlight:SetSize(32,32)
    button:SetHighlightTexture(highlight)
    button:SetScript("OnClick",function(b,mouseButton)
      if not self.trackerEnabled or not QN.IsID(b.questID) then return end
      if mouseButton=="RightButton" or (IsModifiedClick and IsModifiedClick("QUESTWATCHTOGGLE")) then
        self:TrackerQuestClick(b,mouseButton)
      elseif not (ChatFrameUtil and ChatFrameUtil.TryInsertQuestLinkForQuestID(b.questID)) then
        local usageBefore=KHQOL.UsageDiagnostics:Listening() and self:GetTrackedQuest()
        C_SuperTrack.SetSuperTrackedQuestID(b.questID)
        if KHQOL.UsageDiagnostics:Listening() and usageBefore~=self:GetTrackedQuest() then KHQOL.UsageDiagnostics:Emit("feature.quest.manual","change","click",nil,true) end
      end
    end)
    row.Status=button
  end
  button.questID=id; button.popupType=popupType
  local selected=read(C_SuperTrack.GetSuperTrackedQuestID)==id
  button.Background:SetAtlas(selected and "UI-QuestPoi-QuestNumber-SuperTracked" or "UI-QuestPoi-QuestNumber")
  button.Icon:SetAtlas(complete and "UI-QuestIcon-TurnIn-Normal" or
    (selected and "Quest-In-Progress-Icon-Brown" or "Quest-In-Progress-Icon-yellow"),true)
  button:ClearAllPoints(); button:SetPoint("TOPRIGHT",row.Title,"TOPLEFT",-7,5)
  button:Show()
end
function QN:CreateTrackerItem(index)
  local layer=self.trackerItemLayer
  if self.trackerItemButtons[index] then return self.trackerItemButtons[index] end
  local b=CreateFrame("Button",nil,layer,"SecureActionButtonTemplate")
  b:SetSize(28,28); b:RegisterForClicks("AnyUp","AnyDown")
  b:SetAttribute("type","item"); b:SetAttribute("useOnKeyDown",true)
  b.Icon=b:CreateTexture(nil,"ARTWORK"); b.Icon:SetAllPoints()
  b.Cooldown=CreateFrame("Cooldown",nil,b,"CooldownFrameTemplate"); b.Cooldown:SetAllPoints()
  b:SetScript("OnEnter",function(button)
    local index=button.logIndex
    if button.questID then index=read(C_QuestLog.GetLogIndexForQuestID,button.questID) end
    if QN.IsID(index) and GameTooltip then
      self.trackerTooltipOwner=button
      GameTooltip:SetOwner(button,"ANCHOR_LEFT"); GameTooltip:SetQuestLogSpecialItem(index)
      if button.questTitle then GameTooltip:AddLine(button.questTitle,1,.82,0,true) end
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave",function(button)
    if GameTooltip and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    if self.trackerTooltipOwner==button then self.trackerTooltipOwner=nil end
  end)
  self.trackerItemButtons[index]=b; return b
end

-- Prepare a separate combat item tray out of combat. Only the native secure
-- state handler moves these buttons in combat; ordinary list rows remain free
-- to fold/scroll without moving or rewriting any protected item binding.
function QN:PrepareTrackerCombatItems(layer,layout,count)
  if inCombat() or type(RegisterStateDriver)~="function" or type(layer.SetFrameRef)~="function" then return end
  if not layer.combatTitle then
    local title=CreateFrame("Frame",nil,layer);title:SetSize(212,22);title:Hide()
    local background=title:CreateTexture(nil,"BACKGROUND");background:SetAllPoints();background:SetColorTexture(.03,.03,.03,.9)
    local text=title:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");text:SetAllPoints();text:SetText("퀘스트 아이템 · 전투 중 고정");text:SetJustifyH("RIGHT")
    layer.combatTitle=title;layer:SetFrameRef("dockTitle",title)
  end
  layer:SetAttribute("itemCount",count)
  layer:SetAttribute("dockX",math.max(212,layout.x-self:GetTrackerWidth()-24));layer:SetAttribute("dockY",layout.y)
  for i=1,count do
    local item=self.trackerItemButtons[i];local _,_,_,x,y=item:GetPoint()
    item:SetAttribute("inlineX",x);item:SetAttribute("inlineY",y);layer:SetFrameRef("item"..i,item)
  end
  if not layer.combatDriver then
    layer:SetAttribute("_onstate-khqolitems",[[
      local count=self:GetAttribute("itemCount") or 0
      local combat=newstate==1 or newstate=="1"
      local title=self:GetFrameRef("dockTitle")
      if title then
        if combat and count>0 then
          title:ClearAllPoints();title:SetPoint("BOTTOMRIGHT",self,"BOTTOMLEFT",self:GetAttribute("dockX"),self:GetAttribute("dockY")+6);title:Show()
        else title:Hide() end
      end
      for i=1,count do
        local item=self:GetFrameRef("item"..i)
        if item then
          item:ClearAllPoints()
          if combat then
            local col=(i-1)%6;local row=math.floor((i-1)/6)
            item:SetPoint("TOPRIGHT",self,"BOTTOMLEFT",self:GetAttribute("dockX")-col*34,self:GetAttribute("dockY")-row*34)
          else item:SetPoint("TOPRIGHT",self,"BOTTOMLEFT",item:GetAttribute("inlineX"),item:GetAttribute("inlineY")) end
        end
      end
    ]])
    local ok=pcall(RegisterStateDriver,layer,"khqolitems","[combat]1;0")
    layer.combatDriver=ok and true or nil
  end
end

function QN:RefreshTrackerItems()
  if inCombat() then return end
  local layout=self.trackerItemLayout
  local layer=self.trackerItemLayer
  if not layout or not self.trackerScroll:IsShown() then
    if layer then layer:Hide() end
    return
  end
  if not layer then
    -- Independent protected item layer. Keep the last prepared bindings and
    -- matching list geometry during combat; never rewrite secure attributes then.
    layer=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
    layer:SetSize(1,1);layer:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,0);layer:Hide()
    self.trackerItemLayer,self.trackerItemButtons=layer,{}
    layer:HookScript("OnAttributeChanged",function(_,name)
      if name=="state-khqolitems" then self:RequestTrackerLayout() end
    end)
  end
  layer:SetScale(layout.ratio)
  layer:SetFrameStrata(self.trackerAnchor:GetFrameStrata())
  layer:SetFrameLevel(self.trackerScroll:GetFrameLevel()+5)
  local offset=self.trackerScroll:GetVerticalScroll()
  local count=0
  for _,row in ipairs(self.trackerRows) do
    local data=row.questItem
    local y=row.layoutY and row.layoutY-offset
    if data and y and y>=0 and y+28<=layout.height then
      count=count+1
      local item=self:CreateTrackerItem(count)
      item:ClearAllPoints();item:SetPoint("TOPRIGHT",layer,"BOTTOMLEFT",layout.x,layout.y-y)
      item:SetAttribute("item",data.link);item.logIndex=data.index;item.questID=data.questID;item.questTitle=data.title;item.Icon:SetTexture(data.texture)
      local start,duration=read(GetQuestLogSpecialItemCooldown,data.index)
      if QN.IsNumber(start) and QN.IsNumber(duration) then item.Cooldown:SetCooldown(start,duration)
      else item.Cooldown:SetCooldown(0,0) end
      item:Show()
    end
  end
  for i=count+1,#self.trackerItemButtons do
    local item=self.trackerItemButtons[i]
    item:Hide();item:SetAttribute("item",nil);item.logIndex=nil;item.questID=nil;item.questTitle=nil
  end
  layer:SetShown(count>0)
  self:PrepareTrackerCombatItems(layer,layout,count)
end
function QN:AddTrackerText(row,text,y,width,complete)
  if not QN.IsText(text) or text=="" then return y end
  local index=(row.lineCount or 0)+1; row.lineCount=index
  local fs=row.lines[index]
  if not fs then fs=row:CreateFontString(nil,"OVERLAY","ObjectiveTrackerLineFont"); fs:SetJustifyH("LEFT"); row.lines[index]=fs end
  font(fs,self.trackerDB.fontSize); fs:ClearAllPoints(); fs:SetPoint("TOPLEFT",row,"TOPLEFT",8,-y)
  fs:SetWidth(width-8); fs:SetHeight(0); fs:SetText(text)
  if complete then fs:SetTextColor(.6,.6,.6) else fs:SetTextColor(.8,.8,.8) end
  fs:Show(); return y+math.max(self.trackerDB.fontSize,fs:GetStringHeight())+3
end
function QN:RenderTrackerQuest(row,watch,width)
  local id,index=watch.id,watch.logIndex
  row.Title.questID=id; row.Title.regionKey=nil; row.Title.popupType=watch.popupType
  local info=self.trackerQuestData[id] or self:GetTrackerQuestInfo(id,watch.index)
  local tag=self:GetTrackerTag(info); local prefix=info.level and tostring(math.floor(info.level)) or nil
  if tag then prefix=prefix and (prefix.." "..tag) or tag end
  local title=read(C_QuestLog.GetTitleForQuestID,id)
  title=QN.IsText(title) and title or (QN.IsText(watch.title) and watch.title or "퀘스트")
  row.Title.Text:SetText((prefix and ("["..prefix.."] ") or "")..title)
  local nativeTitle=read(SetQuestTitleLevelAndDifficultyColor,id,title)
  local colorCode=QN.IsText(nativeTitle) and nativeTitle:match("^(|c%x%x%x%x%x%x%x%x)")
  if colorCode then
    row.Title.Text:SetText(colorCode..row.Title.Text:GetText().."|r"); row.Title.Text:SetTextColor(1,1,1)
  elseif SetQuestTitleLevelAndDifficultyColor then row.Title.Text:SetTextColor(1,.82,0)
  else
    local color=info.level and GetQuestDifficultyColor and GetQuestDifficultyColor(info.level)
    if color then row.Title.Text:SetTextColor(color.r,color.g,color.b) else row.Title.Text:SetTextColor(1,.82,0) end
  end
  local link,texture
  local complete=QN.IsTrue(read(C_QuestLog.IsComplete,id))
  if QN.IsID(index) and not complete then link,texture=read(GetQuestLogSpecialItemInfo,index) end
  local textWidth=width-(QN.IsText(link) and 36 or 0)
  font(row.Title.Text,self.trackerDB.fontSize)
  row.Title:ClearAllPoints(); row.Title:SetPoint("TOPLEFT"); row.Title:SetWidth(textWidth)
  row.Title.Text:SetHeight(0)
  local titleHeight=math.max(self.trackerDB.fontSize+2,row.Title.Text:GetStringHeight())
  row.Title:SetHeight(titleHeight)
  self:UpdateTrackerStatus(row,id,complete or watch.popupType=="COMPLETE",watch.popupType)
  local y=titleHeight+4
  if watch.popupType then
    y=self:AddTrackerText(row,watch.popupType=="OFFER" and (QUEST_WATCH_QUEST_READY or "퀘스트 수락 가능")
      or (QUEST_WATCH_CLICK_TO_COMPLETE or "클릭하여 완료"),y,textWidth)
  elseif complete then
    local text=QN.IsID(index) and read(GetQuestLogCompletionText,index)
    y=self:AddTrackerText(row,QN.IsText(text) and text or (QUEST_WATCH_QUEST_COMPLETE or "완료"),y,textWidth,true)
  elseif QN.IsTrue(read(C_QuestLog.IsFailed,id)) then
    y=self:AddTrackerText(row,FAILED or "실패",y,textWidth)
  else
    local objectives=read(C_QuestLog.GetQuestObjectives,id)
    if QN.IsTable(objectives) then
      for objectiveIndex,objective in ipairs(objectives) do
        local text,kind,finished
        if QN.IsTable(objective) then
          text,kind,finished=read(function() return objective.text,objective.type,objective.finished end)
        end
        if QN.IsID(index) then
          local nativeText=read(GetQuestLogLeaderBoard,objectiveIndex,index,true)
          if QN.IsText(nativeText) then text=nativeText end
        end
        local percent
        if kind=="progressbar" then
          percent=read(GetQuestProgressBarPercent,id)
          if QN.IsNumber(percent) then text=(QN.IsText(text) and text or "진행도")..string.format(" (%.0f%%)",percent) end
        end
        y=self:AddTrackerText(row,text,y,textWidth,QN.IsTrue(finished))
        if QN.IsNumber(percent) then
          row.barCount=(row.barCount or 0)+1
          local bar=row.bars[row.barCount]
          if not bar then
            bar=CreateFrame("StatusBar",nil,row); bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
            bar:SetStatusBarColor(.26,.42,1); bar:SetMinMaxValues(0,100); row.bars[row.barCount]=bar
          end
          bar:ClearAllPoints(); bar:SetPoint("TOPLEFT",row,"TOPLEFT",8,-y); bar:SetSize(textWidth-8,12)
          bar:SetValue(math.max(0,math.min(100,percent))); bar:Show(); y=y+16
        end
      end
    end
    local required=read(C_QuestLog.GetRequiredMoney,id)
    local money=read(GetMoney)
    if QN.IsNumber(required) and QN.IsNumber(money) and required>money and GetMoneyString then
      y=self:AddTrackerText(row,GetMoneyString(money).." / "..GetMoneyString(required),y,textWidth)
    end
  end
  if read(C_SuperTrack.GetSuperTrackedQuestID)==id then
    y=self:AddTrackerText(row,read(C_QuestLog.GetNextWaypointText,id),y,textWidth)
  end
  if QN.IsText(link) then
    row.questItem={link=link,texture=texture,index=index,questID=id,title=title}
    y=math.max(y,36)
  end
  return math.max(32,y+6)
end
function QN:RestoreNativeTrackerPresentation()
  for frame,original in pairs(self.trackerMasked or {}) do
    local alpha=read(frame.GetAlpha,frame)
    if QN.IsNumber(alpha) and (alpha~=0 or KHQOL.ReadPublicAPI(frame.SetAlpha,frame,original)=="ok") then
      self.trackerMasked[frame]=nil
    end
  end
end
function QN:MaskTrackerHeaderDecorations()
  local function mask(texture)
    if texture and read(texture.IsObjectType,texture,"Texture")==true then self:MaskNativeTrackerRegion(texture) end
  end
  -- Explicit regions from the Forever container/module header templates. The
  -- primary Background atlas includes the gold border and end ornaments.
  -- Do not enumerate textures: buttons, quest icons and progress bars stay intact.
  local header=self.trackerNativeRoot.Header
  if header then mask(header.Background) end
  header=self.objectiveModule and self.objectiveModule.Header
  if header then mask(header.Background); mask(header.Shine); mask(header.Glow) end
end
function QN:MaskNativeTrackerRegion(region)
  local alpha=read(region.GetAlpha,region)
  if not QN.IsNumber(alpha) then return false end
  if alpha==0 then return true end
  if KHQOL.ReadPublicAPI(region.SetAlpha,region,0)~="ok" then return false end
  self.trackerMasked[region]=alpha
  return true
end
local function screenPoint(frame,horizontal,vertical,scale)
  scale=scale or read(frame.GetEffectiveScale,frame)
  local x=read(frame[horizontal],frame)
  local y=read(frame[vertical],frame)
  if QN.IsNumber(x) and QN.IsNumber(y) and QN.IsNumber(scale) and scale>0 then return x*scale,y*scale end
end
function QN:ScrollTracker(delta)
  if not self.trackerEnabled or not self.trackerScroll then return end
  if inCombat() and self.trackerItemLayer and self.trackerItemLayer:IsShown()
      and read(self.trackerItemLayer.GetAttribute,self.trackerItemLayer,"state-khqolitems")~=1 then return end
  self.trackerScroll:SetVerticalScroll(math.max(0,math.min(self.trackerScrollMax or 0,
    self.trackerScroll:GetVerticalScroll()-delta*self.trackerDB.fontSize*3)))
  self:RefreshTrackerItems()
end
function QN:InstallObjectiveTracker()
  if self.trackerScroll or not self.trackerEnabled then return end
  local root,native=ObjectiveTrackerFrame,QuestObjectiveTracker
  if not root or not native or not native.ContentsFrame or not ObjectiveTrackerLineFont then return end
  self.trackerNativeRoot,self.objectiveModule=root,native
  self.trackerMasked={}; self.trackerRows={}
  -- Ordinary rows and the scroll viewport use an independent screen anchor.
  local anchor=CreateFrame("Frame",nil,UIParent)
  anchor:SetSize(1,1);anchor:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,0)
  self.trackerAnchor=anchor
  local scroll=CreateFrame("ScrollFrame",nil,anchor)
  local child=CreateFrame("Frame",nil,scroll)
  child:SetSize(235,1); scroll:SetScrollChild(child)
  scroll:EnableMouse(true); scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel",function(_,delta) self:ScrollTracker(delta) end)
  scroll:Hide(); self.trackerScroll=scroll; self.trackerScrollChild=child
  self.trackerCountLabel=anchor:CreateFontString(nil,"OVERLAY","ObjectiveTrackerHeaderFont")
  self.trackerCountLabel:Hide()
  -- These hooks only enqueue addon work. No native methods/data are changed in
  -- the hook; no native layout is requested by the eventual addon refresh.
  local function changed() self:RequestTrackerLayout() end
  for _,method in ipairs({"UpdateHeaderPosition","Update","SetPoint","SetScale"}) do
    if type(root[method])=="function" then hooksecurefunc(root,method,changed) end
  end
  for _,frame in ipairs({root,native}) do
    for _,script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do frame:HookScript(script,changed) end
  end
  native.ContentsFrame:HookScript("OnSizeChanged",changed)
  if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter",function() self.trackerNativeEditing=true; self:RequestTrackerLayout() end,self)
    EventRegistry:RegisterCallback("EditMode.Exit",function() self.trackerNativeEditing=false; self:TryApplyAutoRegion(); self:RequestTrackerLayout() end,self)
  end
end
-- Container allocation and native quest contents are different measurements.
-- Read all geometry in a common scale, expand into unused container space,
-- and stop before the next visible native objective section. Never move or
-- update those sections to make room for our list.
function QN:TrackerViewportHeight(root,native)
  local function coordinate(f,method)
    local value=QN.Call(f and f[method],f)
    local scale=QN.Call(f and f.GetEffectiveScale,f)
    if not QN.IsNumber(value) or not QN.IsNumber(scale) or scale<=0 then return end
    return value*scale
  end
  local scale=QN.Call(root.GetEffectiveScale,root)
  local top=coordinate(native.ContentsFrame,"GetTop")
  local bottom=coordinate(root,"GetBottom")
  if not QN.IsNumber(scale) or scale<=0 or not top or not bottom then return end
  bottom=math.max(0,bottom)
  self.trackerSectionHooks=self.trackerSectionHooks or {}
  for _,section in ipairs(root.modules or {}) do
    if section~=native then
      if not self.trackerSectionHooks[section] then
        self.trackerSectionHooks[section]=true
        for _,script in ipairs({"OnShow","OnHide","OnSizeChanged"}) do section:HookScript(script,function() self:RequestTrackerLayout() end) end
      end
      if QN.IsTrue(QN.Call(section.IsShown,section)) then
        local nextTop=coordinate(section,"GetTop")
        local height=QN.Call(section.GetHeight,section)
        if not nextTop or not QN.IsNumber(height) then return end
        if height>0 and nextTop<top then bottom=math.max(bottom,nextTop) end
      end
    end
  end
  return math.max(0,(top-bottom)/scale)
end
function QN:RefreshObjectiveQuestCount(root,originX,originY,scale)
  local header=root.Header
  local text=header and header.Text
  local label=self.trackerCountLabel
  if not text then return end
  local left,top=screenPoint(text,"GetLeft","GetTop",read(header.GetEffectiveScale,header))
  local path,size,flags=read(text.GetFont,text)
  local base=root.headerText
  if not QN.IsText(base) then base=read(text.GetText,text) end
  if not left or not QN.IsText(base) or not (QN.IsText(path) or QN.IsNumber(path)) or not QN.IsNumber(size) then return end
  local _,count=read(C_QuestLog.GetNumQuestLogEntries)
  local max=Constants and Constants.QuestLogConsts and Constants.QuestLogConsts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
  label:ClearAllPoints();label:SetPoint("TOPLEFT",self.trackerAnchor,"BOTTOMLEFT",(left-originX)/scale,(top-originY)/scale)
  label:SetFont(path,size,flags or "")
  label:SetText(QN.IsNumber(count) and QN.IsID(max) and string.format("%s ( %d / %d )",base,count,max) or base)
  if self:MaskNativeTrackerRegion(text) then label:Show();return true end
end
function QN:PrepareTrackerViewport()
  local native,scroll=self.objectiveModule,self.trackerScroll
  self:RestoreNativeTrackerPresentation()
  scroll:Hide(); self.trackerCountLabel:Hide()
  local root=self.trackerNativeRoot
  if self:TrackerEditing() or read(root.IsVisible or root.IsShown,root)~=true then return end
  local scale,parentScale=read(root.GetEffectiveScale,root),read(UIParent.GetEffectiveScale,UIParent)
  local originX,originY=screenPoint(UIParent,"GetLeft","GetBottom",parentScale)
  if not originX or not QN.IsNumber(scale) or scale<=0 or not QN.IsNumber(parentScale) or parentScale<=0 then
    self.trackerPending=true;return
  end
  local anchor=self.trackerAnchor
  local ratio=scale/parentScale
  if anchor:GetScale()~=ratio then anchor:SetScale(ratio) end
  local strata=read(root.GetFrameStrata,root)
  if type(strata)=="string" and anchor:GetFrameStrata()~=strata then anchor:SetFrameStrata(strata) end
  local level=read(native.GetFrameLevel,native)
  if QN.IsNumber(level) then
    if anchor:GetFrameLevel()~=level+20 then anchor:SetFrameLevel(level+20) end
    if scroll:GetFrameLevel()~=level+20 then scroll:SetFrameLevel(level+20) end
  end
  local showCount=self:RefreshObjectiveQuestCount(root,originX,originY,scale)
  if showCount then self:MaskTrackerHeaderDecorations() end
  if read(root.IsCollapsed,root)==true or read(native.IsShown,native)~=true or read(native.IsCollapsed,native)==true then return end
  local body=native.ContentsFrame
  local right,top=screenPoint(body,"GetRight","GetTop")
  -- Respect the native allocation: scenario and every other section keep their
  -- existing parents, anchors, heights, update methods and shared dirty driver.
  local viewport=self:TrackerViewportHeight(root,native)
  if not right or not QN.IsNumber(viewport) or viewport<=0 then
    self:RestoreNativeTrackerPresentation();self.trackerCountLabel:Hide();self.trackerPending=true;return
  end
  if not self:MaskNativeTrackerRegion(body) then
    self:RestoreNativeTrackerPresentation();self.trackerCountLabel:Hide();self.trackerPending=true;return
  end
  return {x=(right-originX)/scale,y=(top-originY)/scale,ratio=ratio,height=viewport,showCount=showCount}
end

function QN:RenderObjectiveTracker()
  local locked=inCombat()
  -- Until the secure driver has moved item buttons into their combat tray,
  -- retain matching geometry. No insecure protected-frame mutations occur.
  if locked and self.trackerItemLayer and self.trackerItemLayer:IsShown()
      and read(self.trackerItemLayer.GetAttribute,self.trackerItemLayer,"state-khqolitems")~=1 then self.trackerPending=true;return end
  if self.trackerTooltipOwner then
    if GameTooltip and GameTooltip:IsOwned(self.trackerTooltipOwner) then GameTooltip:Hide() end
    self.trackerTooltipOwner=nil
  end
  self.trackerPending=false
  self.trackerItemLayout=nil
  if self.trackerItemLayer and not locked then self.trackerItemLayer:Hide() end
  if not self.trackerEnabled then
    self.trackerViewport,self.trackerWatches=nil,nil
    if self.trackerScroll then self.trackerScroll:Hide(); self.trackerCountLabel:Hide() end
    if not locked then
      local layer=self.trackerItemLayer
      if layer and layer.combatDriver and type(UnregisterStateDriver)=="function" then
        pcall(UnregisterStateDriver,layer,"khqolitems");layer.combatDriver=nil
      end
      self:RestoreNativeTrackerPresentation()
      if self.trackerEvents then self.trackerEvents:UnregisterAllEvents() end
    end
    return
  end
  self:InstallObjectiveTracker()
  local native,scroll=self.objectiveModule,self.trackerScroll
  if not scroll then return end
  local offset=scroll:GetVerticalScroll()
  local layout=self.trackerViewport
  if locked and layout then
    -- Retain the last valid geometry and the original mask while locked.
    -- Blizzard can still hide or collapse its own tracker.
    local root=self.trackerNativeRoot
    if self.trackerNativeEditing or read(root.IsVisible or root.IsShown,root)==false then
      scroll:Hide();self.trackerCountLabel:Hide();return
    end
    self.trackerCountLabel:SetShown(layout.showCount==true)
    if read(root.IsCollapsed,root)==true or read(native.IsShown,native)==false
      or read(native.IsCollapsed,native)==true then scroll:Hide();return end
  else
    layout=self:PrepareTrackerViewport()
    self.trackerViewport=layout
    if not layout then return end
    scroll:ClearAllPoints();scroll:SetPoint("TOPRIGHT",self.trackerAnchor,"BOTTOMLEFT",layout.x,layout.y)
  end
  local viewport=layout.height
  self:GetTrackerDB()
  local watches,ready=self:CollectTrackerWatches()
  if ready then self.trackerWatches=watches
  elseif locked and self.trackerWatches then watches=self.trackerWatches end
  local groups=self:BuildTrackerGroups(watches)
  local width=self:GetTrackerWidth()
  -- A native POI extends 33px left of the title. Keep that space inside the
  -- clipping viewport while preserving the title's right edge and text width.
  local nativeWidth=QN.Call(native.GetWidth,native)
  local viewportWidth=math.max(width+36,QN.IsNumber(nativeWidth) and nativeWidth or 0)
  scroll:SetSize(viewportWidth,viewport); self.trackerScrollChild:SetWidth(viewportWidth)
  local popupCount=read(GetNumAutoQuestPopUps)
  popupCount=QN.IsNumber(popupCount) and math.max(0,math.min(100,math.floor(popupCount))) or 0
  local y,count=0,0
  local function row()
    -- Without a leading region row, leave room for the first icon's upper edge.
    if count==0 and (not self.trackerDB.groupByRegion or popupCount>0) then y=12 end
    count=count+1
    local r=self:CreateTrackerRow(count); r.lineCount=0; r.barCount=0
    for _,fs in ipairs(r.lines) do fs:Hide() end
    for _,bar in ipairs(r.bars) do bar:Hide() end
    r.questItem=nil; r.layoutY=y
    if r.Status then r.Status:Hide(); r.Status.questID=nil; r.Status.popupType=nil end
    r:ClearAllPoints(); r:SetPoint("TOPRIGHT",self.trackerScrollChild,"TOPRIGHT",0,-y); r:SetWidth(width)
    return r
  end
  for i=1,popupCount do
    local id,kind=read(GetAutoQuestPopUp,i)
    if QN.IsID(id) and (kind=="OFFER" or kind=="COMPLETE") then
      local r=row(); local height=self:RenderTrackerQuest(r,{id=id,index=i,popupType=kind},width)
      r:SetHeight(height); r:Show(); y=y+height
    end
  end
  for _,group in ipairs(groups) do
    if self.trackerDB.groupByRegion then
      local r=row(); local b=r.Title
      b.questID=nil; b.popupType=nil; b.regionKey=group.key
      font(b.Text,self.trackerDB.fontSize+1); b.Text:SetTextColor(1,119/255,95/255)
      b.Text:SetText((self.trackerDB.collapsibleRegions and (group.collapsed and "▶ " or "▼ ") or "")..group.name)
      b:ClearAllPoints(); b:SetPoint("TOPLEFT"); b:SetWidth(width); b.Text:SetHeight(0)
      local height=math.max(self.trackerDB.fontSize+5,b.Text:GetStringHeight()+4)
      b:SetHeight(height); r:SetHeight(height); r:Show(); y=y+height+4
    end
    if not group.collapsed then
      for _,watch in ipairs(group.watches) do
        local r=row(); local height=self:RenderTrackerQuest(r,watch,width)
        r:SetHeight(height); r:Show(); y=y+height
      end
    end
  end
  for i=count+1,#self.trackerRows do
    local r=self.trackerRows[i]; r:Hide()
    if r.Status then r.Status:Hide(); r.Status.questID=nil; r.Status.popupType=nil end
    r.questItem=nil; r.layoutY=nil
  end
  self.trackerScrollChild:SetHeight(math.max(1,y)); self.trackerScrollMax=math.max(0,y-viewport)
  scroll:SetVerticalScroll(math.min(self.trackerScrollMax,offset))
  scroll:Show()
  self.trackerItemLayout=layout
  self:RefreshTrackerItems()
end
function QN:RequestTrackerLayout()
  if not self.trackerEnabled then return end
  self.trackerPending=true
  if self.trackerScheduled then return end
  self.trackerScheduled=true
  local generation=self.trackerGeneration
  C_Timer.After(0,function()
    if generation~=self.trackerGeneration then return end
    self.trackerScheduled=false
    if self.trackerEnabled then self:RenderObjectiveTracker() end
  end)
end
function QN:SetObjectiveTrackerEnabled(enabled)
  self:ResetAutoRegion()
  self:GetTrackerDB(); self.trackerEnabled=enabled==true
  self.trackerGeneration=(self.trackerGeneration or 0)+1
  self.trackerScheduled=false; self.trackerPending=false
  if not self.trackerEvents and self.trackerEnabled then
    local f=CreateFrame("Frame"); self.trackerEvents=f
    f:SetScript("OnEvent",function(_,event,name)
      if event=="ADDON_LOADED" and name~="Blizzard_ObjectiveTracker" then return end
      if event=="PLAYER_REGEN_ENABLED" then self:TryApplyAutoRegion(); self:RenderObjectiveTracker()
      else self:RequestTrackerLayout() end
    end)
  end
  local f=self.trackerEvents
  if f then
    f:UnregisterAllEvents()
    if self.trackerEnabled then
      for _,event in ipairs({"ADDON_LOADED","PLAYER_ENTERING_WORLD","QUEST_LOG_UPDATE","QUEST_LOG_CRITERIA_UPDATE","QUEST_WATCH_LIST_CHANGED",
        "QUEST_WATCH_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","QUEST_AUTOCOMPLETE",
        "QUEST_POI_UPDATE","SUPER_TRACKING_CHANGED","PLAYER_MONEY","BAG_UPDATE_COOLDOWN","PLAYER_REGEN_ENABLED",
        "UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do f:RegisterEvent(event) end
    elseif inCombat() and self.trackerScroll then
      -- Only restoration remains; no stale quest/profile work survives OFF.
      f:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
  end
  if not self.trackerEnabled then self:RenderObjectiveTracker() else self:UpdateAutoRegion(); self:RequestTrackerLayout() end
end
function QN:PrintTrackerLayout()
  self:PrintAutoRegionState()
  self:GetTrackerDB()
  local groups=self:BuildTrackerGroups(self:CollectTrackerWatches())
  if not DEFAULT_CHAT_FRAME then return end
  for _,group in ipairs(groups) do
    DEFAULT_CHAT_FRAME:AddMessage("KHQOL Quest Layout: ["..group.name.."] "..#group.watches.." / "..(group.collapsed and "CLOSED" or "OPEN"))
  end
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Quest Layout: addon-owned; font "..self.trackerDB.fontSize.." / width "..self:GetTrackerWidth())
end
function QN:PrintAutoRegionState()
  if not DEFAULT_CHAT_FRAME then return end
  local t=self:GetTrackerDB();local state=self.autoRegionState;local pending=self.regionReservation
  local id,name,kind=self:PlayerTrackerRegion();local stage
  if not self:AutoRegionEnabled() then stage="OFF / 상위 옵션 또는 모듈 확인"
  elseif state and state.manual then stage="수동 조작 우선"
  elseif pending then
    if not pending.elapsed then stage="대기 중"
    elseif inCombat() then stage="전투 종료 대기"
    elseif self:TrackerEditing() then stage="편집 모드 종료 또는 API 확인 대기"
    else stage="지역·퀘스트 데이터 확인 대기" end
  elseif state and state.taxi then stage="비행·착륙 확인 대기"
  elseif state and state.done and state.zone~=id then stage="새 지역 적용 전"
  elseif state and state.done then stage=state.display and "적용 완료" or "일치 던전 그룹 없음"
  else stage="지역 또는 이동 상태 확인 대기" end
  local function on(value) return value and "ON" or "OFF" end
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Auto Region: v"..KHQOL.VERSION.." / "..stage)
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Auto Region: "..(name or "지역 확인 불가").." / "..(id or "NONE").." / "..(kind or "NONE").." / "..t.autoRegionDelay.."초")
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Auto Region: 자동 "..on(t.autoRegion).." / 그룹 "..on(t.groupByRegion).." / 접기 "..on(t.collapsibleRegions).." / 목록 모듈 "..on(self.trackerEnabled))
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Auto Region: 감지 지역 "..(state and state.zone or "NONE").." / 마지막 적용 "..(state and state.appliedZone or "NONE").." / 펼친 그룹 "..(state and state.selected or "NONE"))
  local taxi=self:TrackerTaxiState()
  DEFAULT_CHAT_FRAME:AddMessage("KHQOL Auto Region: 비행 "..(taxi==nil and "UNKNOWN" or on(taxi)).." / 비행 후 대기 "..on(state and state.taxi).." / 도착 재확인 "..on(self.regionArrivalCheck~=nil))
end
