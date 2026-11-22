local _,K=...
local UI,T=K.UI,K.UI.Theme
local N,R=UI.SettingsNavigation,UI.SettingsRegistry
local H={}
UI.PositionEntry=H

local function copy(route)
  local result={};for k,v in pairs(route or {}) do result[k]=v end;return result
end
function H:Supported(route)
  local key=route and route.module
  if not key then return false end
  if key=="partyFrames" then return route.tab=="frames" end
  if key=="questNavigator" and route.tab=="tracker" then return false end
  return R.positionModules[key]==true
end
function H:Restriction(route)
  if K.PublicCall(InCombatLockdown)==true then return "전투 중에는 위치를 편집할 수 없습니다." end
  if EditModeManagerFrame and K.PublicCall(EditModeManagerFrame.IsShown,EditModeManagerFrame)==true then return "기본 게임 편집 모드를 닫은 후 다시 시도하세요." end
  local key=route.module
  if K.LabLock:IsExperimental(key) and not K.LabLock:IsUnlocked() then return "실험실 접근 잠금을 먼저 해제하세요." end
end
function H:Entries(route)
  if not self:Supported(route) then return {} end
  local key=route.module
  local owners=key=="basicUI" and {"frameMover","nativeAlerts"} or {key=="convenienceParty" and "generalConvenience" or key}
  local result,seen={},{}
  for _,owner in ipairs(owners) do
    local targets,reason=K:DescribePositionTargets(owner)
    if reason then return {},"현재 위치 대상을 확인할 수 없습니다. 설정을 다시 열어 주세요." end
    for _,t in ipairs(targets) do
      N:EditorMeta(t)
      local p=t.settingsRoute
      local same=p.module==key or t.id=="quest" and key=="todo"
      if key=="unitFrames" then
        same=same and p.unit==(route.unit or "player")
        local part=route.part or "basic"
        same=same and (p.part==part or part=="bars" and p.part=="basic")
        if route.category and p.category then same=same and p.category==route.category end
      elseif key=="castBar" then
        same=same and (p.castUnit or "player")== (route.castUnit or "player")
      end
      if same and t.write and not t.linked and not t.readOnly and not seen[t.id] then
        seen[t.id]=true
        -- Keep metadata only. Never retain provider writers/config snapshots.
        result[#result+1]={id=t.id,name=t.name,mode=t.entryMode,route=copy(p)}
      end
    end
  end
  return result
end
function H:EmptyReason(route)
  local key=route.module
  if key=="basicUI" then return "기본창 이동 또는 주사위·알림의 독립 사용 설정을 켜세요." end
  if key=="castBar" and route.castUnit~="target" and K.modules.castBar.linked then return "자원바에 연결된 시전바는 자원바와 함께 이동합니다. 독립 배치에서 편집할 수 있습니다." end
  if key=="experienceBar" then return "모듈 사용과 가로형 배치를 선택하면 편집할 수 있습니다." end
  if key=="tooltip" then return "모듈 사용과 커서 오른쪽 툴팁 배치를 켜세요." end
  if key=="unitFrames" then return "현재 유닛·부품에 이동 가능한 대상이 없습니다. 모듈 사용·간결한 프레임·해당 표시 설정을 확인하세요." end
  return "현재 이동 가능한 대상이 없습니다. 해당 기능의 사용·표시·독립 배치 설정을 확인하세요."
end
function H:Start(id,route,generation)
  local s=K.settings
  if not s or not s:IsShown() or generation~=K.profileGeneration or N:ScrollID(route)~=N:ScrollID(s.currentRoute) then return false end
  local reason=self:Restriction(route)
  if reason then K.PositionEditor:Message(reason);return false end
  local entries=self:Entries(route)
  for _,entry in ipairs(entries) do
    if entry.id==id then return K.PositionEditor:Enter(entry.id,entry.mode,true) end
  end
  K.PositionEditor:Message("선택한 위치의 조건이 바뀌었습니다. 목록을 다시 열어 주세요.")
  s:RefreshPositionEntry()
  return false
end
function H:RegisterAlias(parent,title)
  local route=N:Context(parent);if not route then return end
  route=copy(route);if parent.khqolSection then route.section=parent.khqolSection end
  local item=N:Register(route,title,"상단 위치 편집에서 대상을 선택합니다.","위치 이동 드래그 position")
  if item then item.positionEntry=true end
end
function H:Create(s,header)
  local b
  b=UI:CreateDropdown(header,0,0,132,function() return b and b.positionOptions or {} end,function() end,function(id)
    local selection=b.selection
    if selection then H:Start(id,selection.route,selection.generation) end
  end,function() return b and #b.entries>0 and not b.disabledReason end)
  b.entries={};b.ignoreModuleEnabled=true;b.menuNavigation=true;b.navigationOnly=true
  b.dropdownLabel=function() return #b.entries>1 and "위치 편집 ▼" or "위치 편집" end
  b.FitDropdownWidth=function(self) self:SetSize(132,T.ButtonHeight);self:GetFontString():SetWidth(116) end
  b.beforeOpen=function()
    b:Refresh()
    b.selection={route=copy(s.currentRoute),generation=K.profileGeneration}
    if b.disabledReason then K.PositionEditor:Message(b.disabledReason);return false end
    if #b.entries==1 then H:Start(b.entries[1].id,b.selection.route,b.selection.generation);return false end
  end
  -- The common dropdown owns clipping, scrolling, outside-click and ESC policy.
  -- Supply current descriptions without changing the button into a setting.
  local refresh=b.Refresh
  b.Refresh=function()
    local route=s.currentRoute or {}
    local reason
    b.entries,reason=H:Entries(route)
    local ids={};for _,entry in ipairs(b.entries) do ids[#ids+1]=entry.id end
    local signature=table.concat(ids,"/")
    if b.selection and (b.signature~=signature or b.selection.generation~=K.profileGeneration or N:ScrollID(b.selection.route)~=N:ScrollID(route)) then
      if b.menu then b.menu:Hide() end
      b.selection=nil
    end
    b.signature=signature
    b.disabledReason=H:Restriction(route) or reason or (#b.entries==0 and H:EmptyReason(route) or nil)
    b:SetShown(H:Supported(route))
    if H:Supported(route) then
      local item=N:Register(copy(route),"위치 편집","상단에서 이동 대상을 선택합니다.","드래그 이동 position")
      item.positionEntry=true
    end
    b.positionOptions={}
    for _,entry in ipairs(b.entries) do b.positionOptions[#b.positionOptions+1]={value=entry.id,text=entry.name} end
    refresh()
    b.tooltipDescription=b.disabledReason or "현재 위치에서 편집합니다. 완료로 저장, ESC로 취소합니다."
    -- Search aliases point to the fixed header, with their original route/ID.
    for _,item in pairs(N.items) do if item.positionEntry then item.control=b end end
  end
  -- Use a dynamic option source without another target registry.
  b.positionOptions={}
  b:SetScript("OnHide",function() if b.menu then b.menu:Hide() end;b.selection=nil end)
  UI:AttachTooltip(b,"위치 편집","현재 위치에서 편집합니다. 완료로 저장, ESC로 취소합니다.")
  header.positionButton=b
  function s:RefreshPositionEntry()
    b:Refresh();self:LayoutModuleHeader()
  end
  function s:LayoutModuleHeader()
    if UI.PositionLocks then return UI.PositionLocks:Layout(self,header,b) end
    local width=header:GetWidth();local toggle=header.toggle;local description=header.description
    local actions=(toggle:IsShown() and 108 or 0)+(b:IsShown() and 132 or 0)+(toggle:IsShown() and b:IsShown() and 12 or 0)
    local stacked=width<600 and description:IsShown() and description:GetText()~="" and actions>0
    description:SetWidth(math.max(80,width-(stacked and 0 or actions>0 and actions+16 or 0)))
    local textHeight=description:IsShown() and description:GetStringHeight() or 0
    local top=stacked and textHeight+18 or 0
    toggle:ClearAllPoints();toggle:SetPoint("TOPLEFT",width-108,-top)
    b:ClearAllPoints();b:SetPoint("TOPLEFT",width-actions,-top)
    header:SetHeight(math.max(42,stacked and top+T.ButtonHeight+14 or textHeight+20))
  end
  return b
end
