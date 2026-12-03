local _,K=...
local M=K.modules.basicUI
local call,finite=K.PublicCall,K.IsPublicNumber
local position=K.NativePosition
M.defaults.totemBar={scale=100,position={placed=false,x=0,y=0},summon={hidden=false,placed=false,x=3,y=3},recall={hidden=false,placed=false,x=193,y=3}}
local buttons={summon="MultiCastSummonSpellButton",recall="MultiCastRecallSpellButton"}
local function bound(v,lo,hi,default) return finite(v) and math.max(lo,math.min(hi,v)) or default end
function M:TotemDB()
  local db=self:GetDB().totemBar
  db.scale=bound(db.scale,50,200,100)
  for key in pairs(buttons) do
    local d=db[key];d.x=bound(d.x,-1000,1000,key=="summon" and 3 or 193);d.y=bound(d.y,-1000,1000,3)
  end
  return db
end
function M:QueueTotemApply()
  if self.totemApplying or self.totemQueued or not self:IsEnabled() then return end
  self.totemQueued=true
  C_Timer.After(0,function() M.totemQueued=nil;M:ApplySettings() end)
end
local function canEdit(frame)
  if not frame or not K.IsPublicValue(frame) then return false end
  if frame.IsForbidden and call(frame.IsForbidden,frame)~=false then return false end
  if canaccessobject and call(canaccessobject,frame)~=true then return false end
  if frame.CanBeAccessedInContext and call(frame.CanBeAccessedInContext,frame)~=true then return false end
  for _,key in ipairs({"HasSecretValues","IsAnchoringRestricted","IsAnchoringSecret"}) do
    if frame[key] and call(frame[key],frame)~=false then return false end
  end
  return true
end
local function hideMouse(owner,frame)
  if frame.EnableMouse and frame.IsMouseEnabled then M:Write(owner,frame,"mouse",false) end
  if frame.EnableMouseMotion and frame.IsMouseMotionEnabled then M:Write(owner,frame,"motion",false) end
  for _,child in ipairs({frame:GetChildren()}) do hideMouse(owner,child) end
end
function M:TotemButton(key,frame)
  self.totemButtons=self.totemButtons or {}
  local state=self.totemButtons[key]
  if state and state.frame==frame then return state end
  state={frame=frame,visibility={}};self.totemButtons[key]=state
  state.canApply=function()
    return M:IsEnabled() and M:TotemDB()[key].placed==true
  end
  position:Hook(state,function() M:QueueTotemApply() end)
  frame:HookScript("OnShow",function() M:QueueTotemApply() end)
  return state
end
function M:ApplyTotemBar()
  -- Secure native buttons are never moved, scaled or masked during combat.
  if call(InCombatLockdown)~=false then self.pending=true;return end
  local bar=_G.MultiCastActionBarFrame
  if not bar then return end
  if not canEdit(bar) then self.pending=true;self.propertyDeferred=true;return end
  local active=self:IsEnabled() and not (EditModeManagerFrame and call(EditModeManagerFrame.IsShown,EditModeManagerFrame)==true)
  local db=self:TotemDB()
  self.totemApplying=true
  self.totemRoots=self.totemRoots or {}
  if not self.totemRoots[bar] then
    self.totemRoots[bar]=self:CreateTotemDragRoot(bar)
    bar:HookScript("OnShow",function() M:QueueTotemApply() end)
  end
  self.totemScale=self.totemScale or {}
  if active and db.scale~=100 then self:Write(self.totemScale,bar,"scale",db.scale/100)
  else self:Release(self.totemScale) end
  self:ApplyTotemRoot(self.totemRoots[bar],active,db)
  for key,name in pairs(buttons) do
    local frame=_G[name]
    if frame then
      if canEdit(frame) then
        local state=self:TotemButton(key,frame)
        local d=db[key]
        -- Mask only presentation/input; native learned-spell visibility, click
        -- scripts, spell IDs, bindings and secure attributes remain untouched.
        if active and d.hidden==true then
          self:Write(state.visibility,frame,"alpha",0);hideMouse(state.visibility,frame)
        else self:Release(state.visibility) end
        local ok
        if active and d.placed==true then
          ok=position:Write(state,{{n=5,"BOTTOMLEFT",bar,"BOTTOMLEFT",d.x,d.y}})
        else ok=position:Release(state) end
        if not ok then self.pending=true;self.propertyDeferred=true end
      else self.pending=true;self.propertyDeferred=true end
    end
  end
  self.totemHooks=self.totemHooks or {}
  for _,name in ipairs({"MultiCastSummonSpellButton_Update","MultiCastRecallSpellButton_Update"}) do
    if type(_G[name])=="function" and not self.totemHooks[name] then
      hooksecurefunc(name,function() M:QueueTotemApply() end);self.totemHooks[name]=true
    end
  end
  self.totemApplying=false
end
function M:BuildTotemSettings(l)
  local function db() return M:TotemDB() end
  local function apply() M:ApplySettings() end
  local function available() return _G.MultiCastActionBarFrame~=nil end
  l:Section("토템바")
  l:Description("Alt를 누르면 토템바 위에 이동 영역이 나타납니다. Alt + 왼쪽 드래그로 바 전체를 이동합니다. 전투 중에는 이동할 수 없습니다.")
  l:Slider("토템바 크기",50,200,5,function() return db().scale end,function(v) db().scale=v;apply() end,function(v) return v.." %" end,available)
  l:Description("토템바가 있는 캐릭터에서 적용됩니다. 버튼 위치는 토템바 왼쪽 아래를 기준으로 하며 X는 오른쪽, Y는 위쪽이 +입니다.")
  for _,key in ipairs({"summon","recall"}) do
    local key=key;local label=key=="summon" and "원소의 부름" or "토템의 귀환"
    l:Check(label.." 표시",function() return not db()[key].hidden end,function(v) db()[key].hidden=not v;apply() end,nil,"게임에서 배운 버튼만 표시합니다.")
    l:Check(label.." 위치 직접 지정",function() return db()[key].placed end,function(v) db()[key].placed=v;apply() end)
    for _,axis in ipairs({"x","y"}) do
      local axis=axis
      l:Slider(label.." "..axis:upper().." 위치",-1000,1000,1,function() return db()[key][axis] end,
        function(v) db()[key][axis]=v;db()[key].placed=true;apply() end,function(v) return v.." px" end,available)
    end
  end
  local f=CreateFrame("Frame",nil,l.page);f:SetWidth(l.page:GetWidth())
  local b=K.UI:CreateBuilder(f,0)
  b:Button("토템바 위치 초기화",function()
    M:StopTotemDrag(false);db().position={placed=false,x=0,y=0};apply()
  end)
  b:Button("토템바 설정 초기화",function()
    local d=M:GetDB();d.totemBar=K.CopyProfileValue(M.defaults.totemBar);apply()
  end)
  l:Fields(f,-b.y)
  l:EndSection()
end
