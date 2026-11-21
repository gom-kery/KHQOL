local _, KHQOL = ...
local UI,T=KHQOL.UI,KHQOL.UI.Theme
local R=UI.SettingsRegistry

-- One presenter owns tab state, cached bodies and dynamic body heights.
local Group={}
UI.SettingsGroups={}
function UI:NewSettingsGroup(id)
  if self.SettingsGroups[id] then return self.SettingsGroups[id] end
  local group=setmetatable({id=id,tabs={},selected=assert(R.orders[id])[1]}, {__index=Group})
  self.SettingsGroups[id]=group
  return group
end
function Group:RegisterTab(id,title,build)
  local meta=assert(R.groups[self.id][id],"Unknown KHQOL settings tab: "..id)
  self.selected=self.selected or id
  self.tabs[#self.tabs+1]={id=id,title=meta.tabTitle or meta.title,build=build,meta=meta,registration=#self.tabs+1}
end
function Group:BuildSettings(content,y,host,tabY)
  if self.id=="labs" and not KHQOL.LabLock:IsUnlocked() then return KHQOL.LabLock:BuildLockedSettings(content,y) end
  host=host or content;tabY=tabY or y
  if #self.tabs==0 then
    local b=UI:CreateBuilder(content,y);b:Description("이 카테고리에 설치된 기능이 없습니다.",true)
    content.contentHeight=-b.y+T.ContentPadding;host:SetHeight(1);return b.y
  end
  local order=R.orders[self.id] or {};local rank={}
  for i,id in ipairs(order) do if not rank[id] then rank[id]=i end end
  table.sort(self.tabs,function(a,b)
    -- Extensions and partial installations can register valid tabs that are
    -- absent from the preferred order. Keep them in registration order.
    local ai=rank[a.id] or #order+a.registration
    local bi=rank[b.id] or #order+b.registration
    return ai<bi
  end)
  local positions,height={},0
  local familyTabs,familySelection,familyButtons={},{},{}
  for _,tab in ipairs(self.tabs) do
    local family=tab.meta.family
    if family then
      familyTabs[family]=familyTabs[family] or {}
      table.insert(familyTabs[family],tab)
    end
  end
  -- Display families are a separate navigation depth below the category rule.
  -- Keep their buttons out of the top-level tab header and its scroll budget.
  local familyHost
  if next(familyTabs) and R.pageNames and R.pageNames[self.id] and KHQOL.settings.familyHeaderViewport then
    familyHost=CreateFrame("Frame",nil,KHQOL.settings.familyHeaderViewport)
    familyHost:SetWidth(host:GetWidth());familyHost:SetHeight(1);familyHost:Hide()
    content.familyHeader=familyHost
  end
  local function topTab(tab)
    return not tab.meta.family or familyTabs[tab.meta.family][1]==tab
  end
  local function titleWidth(title,measure)
    measure:SetText(title)
    return math.ceil(measure:GetStringWidth())+24
  end
  local categoryLabels={}
  local measure=host:CreateFontString(nil,"OVERLAY"); measure:SetFont(UI:Font(),T.LabelFontSize,"")
  local x,top=0,tabY
  for _,tab in ipairs(self.tabs) do
    if tab.meta.category then
      if x>0 then top=top-T.ButtonHeight-T.RowGap end
      local label=UI:CreateDescription(host,tab.meta.category,0,top);categoryLabels[tab.id]=label
      label:SetWidth(host:GetWidth()); top=top-22; x=0
    end
    if topTab(tab) then
      local width=titleWidth(tab.meta.family or tab.title,measure)
      if x>0 and x+width>host:GetWidth() then x=0;top=top-T.ButtonHeight-T.RowGap end
      positions[tab.id]={x=x,y=top,width=width}; x=x+width+T.RowGap
    end
    tab.subWidth=tab.meta.family and titleWidth(tab.title,measure) or nil
  end
  measure:Hide(); height=tabY-top+T.ButtonHeight+T.SectionGap
  local bodyY=host==content and y-height or y
  if host~=content then host:SetHeight(-tabY+height) end
  local buttons,panels={},{}
  content.tabsBuilding=true
  content.tabPanels,content.tabButtons=panels,buttons
  -- Compatibility aliases for existing callers; internal code uses neutral names.
  if self.id=="bars" then content.barsPanels=panels;content.tabHeader=host end
  local function updateHeight(panel)
    content.contentHeight=-bodyY+panel:GetHeight()+T.ContentPadding
    if KHQOL.settings and KHQOL.settings.activeContent==content then KHQOL.settings:UpdateContentHeight() end
  end
  local function selectTab(id)
    if content.tabsBuilding then return end
    if self.id=="labs" and not KHQOL.LabLock:IsUnlocked() then
      if KHQOL.settings then KHQOL.settings:ShowPage("labs") end
      return
    end
    local panel=panels[id];if not panel then return end
    if KHQOL.settings and KHQOL.settings.activeContent==content then UI.SettingsNavigation:RememberScroll(KHQOL.settings) end
    UI:CloseDropdown();UI:CloseColorPicker()
    if content.activePanel and content.activePanel~=panel then UI:CancelInputs(content.activePanel) end
    self.selected=id
    local selectedMeta=R.groups[self.id][id]
    if selectedMeta.logicalGroup and UI.SettingsGroups[selectedMeta.logicalGroup] then UI.SettingsGroups[selectedMeta.logicalGroup].selected=selectedMeta.logicalTab end
    local meta=R.groups[self.id][id]
    local family=meta.family
    if family then familySelection[family]=id end
    for _,tab in ipairs(self.tabs) do
      if topTab(tab) then UI:SetButtonSelected(buttons[tab.id],tab.id==id or family~=nil and tab.meta.family==family) end
      if familyButtons[tab.id] then
        familyButtons[tab.id]:SetShown(tab.meta.family==family)
        UI:SetButtonSelected(familyButtons[tab.id],tab.id==id)
      end
      if tab.id~=id then panels[tab.id]:Hide() end
    end
    if host.ReflowTabs and next(familyTabs) then host:ReflowTabs() end
    content.activePanel=panel;panel:Show()
    if panel:GetWidth()~=content:GetWidth() then panel:SetWidth(content:GetWidth()) end
    if panel.RefreshTab then panel:RefreshTab() end
    -- Refresh runs the registered layout sentinels and ReflowSettingsRoot once.
    -- A separate pre-pass repeats the same selected-panel layout on every click.
    UI:Refresh(panel);updateHeight(panel)
    if KHQOL.settings then
      if KHQOL.settings.SetSettingsFamilyHeader then KHQOL.settings:SetSettingsFamilyHeader(family and familyHost or nil) end
      KHQOL.settings:SetModuleSubHeader(panel.fixedHeader)
      KHQOL.settings:SetPageScrollLayout(self.id)
      KHQOL.settings:SetModuleHeader(meta)
      if family then KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path({module=meta.key})) end
      if meta.sharedTabs and not meta.screen then
        local p={module=meta.key,tab=id}
        KHQOL.settings.currentRoute=p;KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path(p))
      end
      if self.id=="quest" then
        local p={module="questNavigator",tab=id}
        KHQOL.settings.currentRoute=p;KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path(p))
      end
      if meta.key=="unitFrames" then
        local p=UI.SettingsNavigation:UnitRoute(panel.selectedUnit,panel.selectedPart,panel.selectedAuraCategory)
        KHQOL.settings.currentRoute=p;KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path(p))
      end
      if meta.key=="castBar" then
        local p={module="castBar",castUnit=panel.selectedCastUnit}
        KHQOL.settings.currentRoute=p;KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path(p))
      end
      if meta.screen then
        local route=KHQOL.settings.currentRoute or {}
        route.screen=meta.screen
        KHQOL.settings.currentRoute=route
        KHQOL.settings.pageTitle:SetText(UI.SettingsNavigation:Path(route))
      end
      if panel.ActivateHeader then panel:ActivateHeader() end
      KHQOL.settings:RefreshPositionLocks();KHQOL.settings:SetPageScrollLayout(self.id)
      if KHQOL.settings.activeContent==content then UI.SettingsNavigation:RestoreScroll(KHQOL.settings) end
    end
  end
  content.SelectSettingsTab=selectTab
  content.SelectAlertTab=selectTab;content.SelectBarsTab=selectTab
  for _,tab in ipairs(self.tabs) do
    local id=tab.id
    local pos=positions[id]
    local family=tab.meta.family
    if pos then
      buttons[id]=UI:CreateButton(host,family or tab.title,pos.x,pos.y,pos.width,function() selectTab(familySelection[family] or id) end)
      buttons[id].navigationOnly=true
      buttons[id].settingsFamilyTab=family
    end
    if family then
      familyButtons[id]=UI:CreateButton(familyHost or host,tab.title,0,tabY,tab.subWidth,function() selectTab(id) end)
      familyButtons[id].navigationOnly=true;familyButtons[id]:Hide()
      content.tabButtons["family:"..id]=familyButtons[id]
    end
    local panel=CreateFrame("Frame",nil,content);panel:SetPoint("TOPLEFT",0,bodyY);panel:SetWidth(content:GetWidth());panel:Hide()
    panel.settingsModuleKey=tab.meta.key;panel.settingsRoute=tab.meta.screen and R:ScreenRoute(tab.meta) or {module=tab.meta.key or tab.meta.id=="general" and "generalConvenience" or self.id,tab=(self.id=="quest" or tab.meta.sharedTabs) and id or nil}; panel.moduleKey=tab.meta.key;panel.uiControls={};panels[id]=panel
    panel:HookScript("OnSizeChanged",function() if self.selected==id then updateHeight(panel) end end)
  end
  -- Allocate every tab before a builder can trigger a refresh or selection.
  for _,tab in ipairs(self.tabs) do
    local panel=panels[tab.id]
    local bottom=tab.build(panel,0);panel:SetHeight(math.max(1,-bottom))
  end
  local selfGroup=self
  if familyHost then
    function familyHost:ReflowTabs()
      local selected=R.groups[selfGroup.id][selfGroup.selected]
      local family=selected and selected.family
      local left,top=0,-T.RowGap
      if not family then self:SetHeight(1);return end
      for _,tab in ipairs(familyTabs[family]) do
        local width=tab.subWidth
        if left>0 and left+width>self:GetWidth() then left=0;top=top-T.ButtonHeight-T.RowGap end
        local button=familyButtons[tab.id]
        button:ClearAllPoints();button:SetPoint("TOPLEFT",left,top)
        left=left+width+T.RowGap
      end
      self:SetHeight(-top+T.ButtonHeight+T.RowGap)
    end
  end
  function host:ReflowTabs()
    if host.khqolPageIntro then tabY=UI:LayoutPageIntro(host)-T.RowGap end
    local left,top=0,tabY
    for _,tab in ipairs(selfGroup.tabs) do
      local button=buttons[tab.id]
      if button then
        local width=positions[tab.id].width
        if tab.meta.category then
          top=top-(left>0 and T.ButtonHeight+T.RowGap or 0)
          local label=categoryLabels[tab.id];label:ClearAllPoints();label:SetPoint("TOPLEFT",0,top);label:SetWidth(host:GetWidth())
          top=top-math.max(22,label:GetStringHeight()+6);left=0
        end
        if left>0 and left+width>host:GetWidth() then left=0;top=top-T.ButtonHeight-T.RowGap end
        button:ClearAllPoints();button:SetPoint("TOPLEFT",left,top);left=left+width+T.RowGap
      end
    end
    local selected=R.groups[selfGroup.id][selfGroup.selected]
    local family=selected and selected.family
    if family and not familyHost then
      left=0;top=top-T.ButtonHeight-T.RowGap
      for _,tab in ipairs(familyTabs[family]) do
        local width=tab.subWidth
        if left>0 and left+width>host:GetWidth() then left=0;top=top-T.ButtonHeight-T.RowGap end
        local button=familyButtons[tab.id]
        button:ClearAllPoints();button:SetPoint("TOPLEFT",left,top)
        left=left+width+T.RowGap
      end
    end
    host:SetHeight(-top+T.ButtonHeight+T.SectionGap)
    if familyHost then familyHost:SetWidth(host:GetWidth());familyHost:ReflowTabs() end
  end
  content.tabsBuilding=nil
  selectTab(self.selected)
  return -content.contentHeight+T.ContentPadding
end
function UI:EmbedModulePanel(content,panel,y,refresh)
  if not panel then return y end
  panel:SetParent(content);panel:ClearAllPoints();panel:SetPoint("TOPLEFT",0,y)
  panel:SetScale(1);panel:SetWidth(content:GetWidth())
  -- Legacy panels were created under UIParent before this tab existed.
  -- Put their regions and controls above the current settings body, including
  -- descendants whose old levels did not follow the reparented panel.
  local function raiseChildren(frame)
    local level=frame:GetFrameLevel()
    for _,child in ipairs({frame:GetChildren()}) do
      if child:GetFrameLevel()<=level then child:SetFrameLevel(level+1) end
      raiseChildren(child)
    end
  end
  local function resize() content:SetHeight(-y+panel:GetHeight()) end
  panel:HookScript("OnSizeChanged",resize)
  function content:RefreshTab()
    panel:SetFrameLevel(content:GetFrameLevel()+1)
    if refresh then refresh() end
    raiseChildren(panel)
    resize();UI:Refresh(panel)
    -- Showing the outer tab alone does not unhide an independently hidden child.
    if not panel:IsShown() then panel:Show() end
  end
  content:RefreshTab()
  return -content:GetHeight()
end
-- Kept as an external settings-builder entry point; headers now belong to host.
function UI:BuildModuleTab(content,key,title,description,build)
  if KHQOL.LabLock:IsExperimental(key) and not KHQOL.LabLock:IsUnlocked() then return KHQOL.LabLock:BuildLockedSettings(content,0) end
  content.moduleKey=key;return build(content,0)
end
function UI:RefreshSettingsViews()
  if KHQOL.settings and KHQOL.settings.FitScreen then KHQOL.settings:FitScreen() end
  local s=KHQOL.settings;if not s then return end
  -- Stable storage tables let cached controls read current values on next show.
  -- Reflow/refresh only the page which is actually visible.
  if s.activeContent then self:Refresh(s.activeContent) end
  local fc=KHQOL.modules.clock;local fbr=ForeverBuffReminder;local fr=KHQOL.modules.range
  do
    local panel=s.activeContent and s.activeContent.activePanel
    if panel and panel.moduleKey=="clock" and fc and fc.RefreshSettings then fc:RefreshSettings() end
    if panel and panel.moduleKey=="range" and fr and fr.UpdateSettings then fr:UpdateSettings() end
  end
  if fbr and s.activeContent and s.activeContent.activePanel
    and s.activeContent.activePanel.moduleKey=="buffReminder" and fbr.RefreshSettings then fbr:RefreshSettings() end
  if UI.SettingsNavigation then UI.SettingsNavigation:CancelSearch(s) end
  local route=s.currentRoute
  if route and s:IsShown() then UI.SettingsNavigation:Open(route,nil,true) else s:ShowPage(route or "general") end
  if route and route.tab and s.activeContent and s.activeContent.tabPanels and s.activeContent.tabPanels[route.tab] then s.activeContent.SelectSettingsTab(route.tab) end
end
function UI:RequestModuleReset(key)
  if KHQOL.LabLock:IsExperimental(key) and not KHQOL.LabLock:IsUnlocked() then return end
  local meta=KHQOL.settings and KHQOL.settings.currentModuleKey==key and KHQOL.settings.currentModuleMeta or R.screens and R.screens[R.defaultScreens[key]] or R.modules[key];if not meta then return end
  StaticPopup_Show("KHQOL_RESET_MODULE",meta.title..(meta.screen and " 설정\n" or " 모듈\n")..R:ResetScope(key),nil,
    {key=key,profile=KHQOL:GetCurrentProfileName(),generation=KHQOL.profileGeneration})
end
function UI:AcceptModuleReset(data)
  local key=type(data)=="table" and data.key or data
  if type(data)=="table" and (data.profile~=KHQOL:GetCurrentProfileName() or data.generation~=KHQOL.profileGeneration) then
    KHQOL:ProfileMessage("프로필이 변경되었습니다. 초기화 대상을 다시 확인하세요.");return
  end
  local ok,message=KHQOL:ResetProfileModule(key)
  if not ok then KHQOL:ProfileMessage(message) end
end

function UI:Confirmation(data)
  data=data or {};data.profile=KHQOL:GetCurrentProfileName();data.generation=KHQOL.profileGeneration
  return data
end
function UI:IsCurrentConfirmation(data)
  if type(data)~="table" or data.profile~=KHQOL:GetCurrentProfileName() or data.generation~=KHQOL.profileGeneration then
    KHQOL:ProfileMessage("프로필이 변경되었습니다. 대상을 다시 확인하세요.");return false
  end
  return true
end
