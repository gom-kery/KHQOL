local _,K=...
local M=K.modules.basicUI
local call,finite,position=K.PublicCall,K.IsPublicNumber,K.NativePosition
local function combat() return call(InCombatLockdown)~=false end
local function ratio(frame)
  local scale,parent=call(frame.GetEffectiveScale,frame),call(UIParent.GetEffectiveScale,UIParent)
  if finite(scale) and finite(parent) and scale>0 and parent>0 then return scale/parent end
end
local function center(frame)
  local status,x,y=K.ReadPublicAPI(frame.GetCenter,frame)
  local r=ratio(frame)
  if status=="ok" and finite(x) and finite(y) and r then return x*r,y*r,r end
end
local function boundedCenter(frame,x,y)
  local w,h=call(UIParent.GetWidth,UIParent),call(UIParent.GetHeight,UIParent)
  local fw,fh=call(frame.GetWidth,frame),call(frame.GetHeight,frame)
  local r=ratio(frame)
  if not finite(x) or not finite(y) or not finite(w) or not finite(h) or not finite(fw) or not finite(fh) or not r then return end
  local halfW,halfH=math.min(w/2,fw*r/2),math.min(h/2,fh*r/2)
  return math.max(halfW,math.min(w-halfW,x)),math.max(halfH,math.min(h-halfH,y)),r
end
function M:WriteTotemCenter(state,x,y)
  if combat() then return false end
  local x,y,r=boundedCenter(state.frame,x,y)
  if not x then return false end
  -- Saved coordinates use UIParent units; SetPoint offsets use the bar scale.
  local ok=position:Write(state,{{n=5,"CENTER",UIParent,"BOTTOMLEFT",x/r,y/r}})
  if not ok then self.pending=true;self.propertyDeferred=true end
  return ok
end
function M:StopTotemDrag(save)
  local drag=self.totemDrag
  if not drag then return end
  self.totemDrag=nil
  local h=drag.state.handle
  h:SetScript("OnUpdate",nil);h:StopMovingOrSizing()
  local db=self:TotemDB()
  if save and not combat() and self:IsEnabled() and drag.db==db and drag.generation==K.profileGeneration then
    local x,y=center(h)
    x,y=boundedCenter(drag.state.frame,x,y)
    if x then db.position={placed=true,x=x,y=y} end
  end
  -- The independently parented, unprotected handle can stop in combat.
  -- All native bar restoration still goes through the deferred settings path.
  self:ApplySettings()
end
function M:RefreshTotemHandle(state,active)
  local h=state.handle
  if self.totemDrag and self.totemDrag.state==state then return end
  local show=active and not combat() and call(IsAltKeyDown)==true and call(state.frame.IsShown,state.frame)==true
  local x,y,r=center(state.frame)
  local w,hgt=call(state.frame.GetWidth,state.frame),call(state.frame.GetHeight,state.frame)
  if show and x and finite(w) and finite(hgt) then
    h:ClearAllPoints();h:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
    h:SetSize(w*r,hgt*r);h:Show()
  else h:Hide() end
end
function M:ApplyTotemRoot(state,active,db)
  local drag=self.totemDrag
  if drag and (not active or drag.db~=db or drag.generation~=K.profileGeneration) then self:StopTotemDrag(false);drag=nil end
  if not drag then
    local p=db.position
    local ok
    if active and p.placed==true and finite(p.x) and finite(p.y) then ok=self:WriteTotemCenter(state,p.x,p.y)
    else ok=position:Release(state) end
    if not ok then self.pending=true;self.propertyDeferred=true end
  end
  self:RefreshTotemHandle(state,active)
end
function M:CreateTotemDragRoot(bar)
  local state={frame=bar}
  state.canApply=function() return M:IsEnabled() and M:TotemDB().position.placed==true end
  position:Hook(state,function() M:QueueTotemApply() end)
  -- No mouse or click scripts on the native action buttons are replaced.
  local h=CreateFrame("Frame",nil,UIParent);state.handle=h
  h:SetFrameStrata("DIALOG");h:SetMovable(true);h:SetClampedToScreen(true)
  h:EnableMouse(true);h:RegisterForDrag("LeftButton");h:Hide()
  local bg=h:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.1,.7,1,.25)
  local text=h:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  text:SetPoint("CENTER");text:SetText("Alt + 드래그")
  h:SetScript("OnDragStart",function()
    if combat() or call(IsAltKeyDown)~=true or not M:IsEnabled() or call(bar.IsShown,bar)~=true or not state.originalPoints or #state.originalPoints==0 then return end
    M.totemDrag={state=state,db=M:TotemDB(),generation=K.profileGeneration}
    h:StartMoving()
    h:SetScript("OnUpdate",function()
      local drag=M.totemDrag
      if not drag or drag.state~=state then return end
      if combat() then M:StopTotemDrag(false);h:Hide();return end
      if drag.db~=M:TotemDB() or drag.generation~=K.profileGeneration or not M:IsEnabled() then M:StopTotemDrag(false);return end
      local x,y=center(h)
      if x and not M:WriteTotemCenter(state,x,y) then M:StopTotemDrag(false) end
    end)
  end)
  h:SetScript("OnDragStop",function() M:StopTotemDrag(true) end)
  h:SetScript("OnHide",function() M:StopTotemDrag(false) end)
  bar:HookScript("OnHide",function() M:StopTotemDrag(false);h:Hide() end)
  if not self.totemDragEvents then
    local events=CreateFrame("Frame");self.totemDragEvents=events
    for _,event in ipairs({"MODIFIER_STATE_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent",function(_,event)
      if event=="MODIFIER_STATE_CHANGED" then
        if call(IsAltKeyDown)~=true then M:StopTotemDrag(true) end
      elseif event=="PLAYER_REGEN_DISABLED" then M:StopTotemDrag(false) end
      M:ApplySettings()
      if combat() then for _,root in pairs(M.totemRoots or {}) do root.handle:Hide() end end
    end)
  end
  return state
end
