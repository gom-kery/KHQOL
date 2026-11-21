local _,K=...
local C=K.modules.castBar
local call=K.PublicCall
local drawLayers={"BACKGROUND","BORDER","ARTWORK","OVERLAY","HIGHLIGHT"}

-- Native alpha animations bypass SetAlpha hooks. Mask only drawing, leaving
-- the stock animation, OnFinished, value updates and cast lifecycle running.
-- Draw-layer flags are UI state: require public booleans and restore the latest
-- native/addon requests, including layers which were already disabled.
function C:SetTargetDrawLayers(owner,suppress)
  local source=owner.source
  if not suppress then
    if not owner.layerStates then owner.layersSuppressed=nil;return true end
    owner.layersSuppressed=nil;owner.writingLayers=true
    local restored=true
    for _,layer in ipairs(drawLayers) do
      local on=owner.layerStates[layer]
      if on~=nil and not pcall(source.SetDrawLayerEnabled,source,layer,on) then restored=false end
    end
    owner.writingLayers=nil
    for _,layer in ipairs(drawLayers) do
      local wanted=owner.layerStates[layer]
      if wanted~=nil then
        local status,on=K.ReadPublicAPI(source.IsDrawLayerEnabled,source,layer)
        if status~="ok" or type(on)~="boolean" or on~=wanted then restored=false end
      end
    end
    if restored then owner.layerStates=nil end
    return restored
  end
  if owner.layersSuppressed then return true end
  if owner.layerStates and not self:SetTargetDrawLayers(owner,false) then return false end
  if type(source.IsDrawLayerEnabled)~="function" or type(source.SetDrawLayerEnabled)~="function"
    or type(source.DisableDrawLayer)~="function" then return false end
  local states={}
  for _,layer in ipairs(drawLayers) do
    local status,on=K.ReadPublicAPI(source.IsDrawLayerEnabled,source,layer)
    if status~="ok" or type(on)~="boolean" then return false end
    states[layer]=on
  end
  owner.layerStates=states;owner.writingLayers=true
  local masked=true
  for _,layer in ipairs(drawLayers) do if not pcall(source.DisableDrawLayer,source,layer) then masked=false end end
  owner.writingLayers=nil
  for _,layer in ipairs(drawLayers) do
    local status,on=K.ReadPublicAPI(source.IsDrawLayerEnabled,source,layer)
    if status~="ok" or type(on)~="boolean" or on~=false then masked=false end
  end
  if not masked then self:SetTargetDrawLayers(owner,false);return false end
  owner.layersSuppressed=true
  return true
end

-- Blizzard owns the cast lifecycle. Forward widget values as-is to the
-- corresponding display setters. A restricted value never drives Lua logic.
local function copyValue(destination,setter,source,getter)
  if not source or type(source[getter])~="function" then return false end
  local ok,a,b=pcall(source[getter],source)
  if not ok then return false end
  local sent
  if getter=="GetMinMaxValues" then sent=pcall(destination[setter],destination,a,b)
  else sent=pcall(destination[setter],destination,a) end
  return sent
end

function C:SyncTargetCastVisibility(owner)
  local bar,source=owner.bar,owner.source
  if not owner.active or not self:IsEnabled() or not self.db.targetPosition.enabled
    or call(EditModeManagerFrame and EditModeManagerFrame.IsShown,EditModeManagerFrame)==true then
    self:SetTargetDrawLayers(owner,false);self:SetTargetNativeAlpha(owner,false)
    bar:Hide()
    return
  end
  if not owner.valuesReady then return end
  if owner.finished then
    bar:Hide()
    return
  end
  if not copyValue(bar,"SetShown",source,"IsVisible") then
    self:SetTargetDrawLayers(owner,false);self:SetTargetNativeAlpha(owner,false)
    bar:Hide()
    return
  end
  if not self:SetTargetDrawLayers(owner,true) then
    self:SetTargetNativeAlpha(owner,false);bar:Hide()
    self.targetPending=true;self.targetPositionReason="대상 시전바의 원본 표시를 안전하게 숨길 수 없습니다. API 지원·접근 상태를 확인한 뒤 다시 적용합니다."
    return
  end
  if not self:SetTargetNativeAlpha(owner,true) then bar:Hide() end
end

function C:SetTargetNativeAlpha(owner,suppress)
  if suppress==owner.suppressed then return true end
  owner.writingAlpha=true
  local ok=pcall(owner.source.SetAlpha,owner.source,suppress and 0 or owner.nativeAlpha)
  owner.writingAlpha=false
  if ok then owner.suppressed=suppress end
  return ok
end

function C:SyncTargetCastValues(owner)
  if not owner.active then return end
  local bar,source=owner.bar,owner.source
  owner.valuesReady=copyValue(bar,"SetMinMaxValues",source,"GetMinMaxValues")
    and copyValue(bar,"SetValue",source,"GetValue")
  if not owner.valuesReady then
    self:SetTargetDrawLayers(owner,false);self:SetTargetNativeAlpha(owner,false)
    bar:Hide()
    return
  end
  if not copyValue(owner.icon,"SetTexture",source.Icon,"GetTexture") then owner.icon:SetTexture(nil) end
  if not copyValue(owner.name,"SetText",source.Text,"GetText") then owner.name:SetText("") end
  if not copyValue(owner.time,"SetText",source.CastTimeText,"GetText") then owner.time:SetText("") end
  self:SyncTargetCastVisibility(owner)
end

function C:CreateTargetCastDisplay(source,root)
  self.targetDisplays=self.targetDisplays or setmetatable({}, {__mode="k"})
  local owner=self.targetDisplays[source]
  if owner then return owner end
  -- An independent UIParent bar is never moved by TargetSpellBar:AdjustPosition.
  local bar=CreateFrame("StatusBar",nil,UIParent)
  bar:EnableMouse(false);bar:SetFrameStrata("MEDIUM");bar:Hide()
  local background=bar:CreateTexture(nil,"BACKGROUND",nil,-1)
  background:SetTexture(self.textures.FLAT);background:SetAllPoints(bar)
  owner={bar=bar,source=source,background=background,active=false,suppressed=false,nativeAlpha=1}
  owner.icon=bar:CreateTexture(nil,"ARTWORK")
  owner.name=bar:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  owner.time=bar:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  owner.name:SetWordWrap(false);owner.name:SetMaxLines(1)
  self.targetDisplays[source]=owner

  local function layerRequest(layer,on)
    if owner.writingLayers or not owner.layerStates or not K.IsPublicValue(layer) or type(layer)~="string" or owner.layerStates[layer]==nil then return end
    if K.IsPublicValue(on) and on==nil then on=false end -- API default is false.
    if not K.IsPublicValue(on) or type(on)~="boolean" then
      -- Preserve an unreadable newer native request instead of overwriting it.
      owner.layerStates[layer]=nil
      C:ReleaseTargetCastDisplay();C.targetPending=true
      C.targetPositionReason="대상 시전바의 표시 상태를 읽을 수 없어 원본 표시로 복원합니다."
      return
    end
    owner.layerStates[layer]=on
    if owner.active and owner.layersSuppressed then
      owner.writingLayers=true
      local ok=pcall(source.DisableDrawLayer,source,layer)
      owner.writingLayers=nil
      if not ok then C:ReleaseTargetCastDisplay();C.targetPending=true end
    end
  end
  if type(source.EnableDrawLayer)=="function" then hooksecurefunc(source,"EnableDrawLayer",function(_,layer) layerRequest(layer,true) end) end
  if type(source.DisableDrawLayer)=="function" then hooksecurefunc(source,"DisableDrawLayer",function(_,layer) layerRequest(layer,false) end) end
  if type(source.SetDrawLayerEnabled)=="function" then hooksecurefunc(source,"SetDrawLayerEnabled",function(_,layer,on) layerRequest(layer,on) end) end

  for _,method in ipairs({"SetMinMaxValues","SetValue"}) do
    if type(source[method])=="function" then
      hooksecurefunc(source,method,function(_,...)
        if owner.active and not pcall(bar[method],bar,...) then
          owner.valuesReady=false
          C:SetTargetDrawLayers(owner,false);C:SetTargetNativeAlpha(owner,false);bar:Hide()
        end
      end)
    end
  end
  hooksecurefunc(source,"SetAlpha",function(_,alpha)
    if owner.writingAlpha then return end
    owner.nativeAlpha=alpha
    if owner.active then
      pcall(bar.SetAlpha,bar,alpha)
      if owner.suppressed then
        owner.suppressed=false
        if not C:SetTargetNativeAlpha(owner,true) then bar:Hide() end
      end
    end
  end)
  for _,entry in ipairs({{source.Text,owner.name,"SetText"},{source.CastTimeText,owner.time,"SetText"},
      {source.Icon,owner.icon,"SetTexture"}}) do
    local original,copy,method=unpack(entry)
    if original and type(original[method])=="function" then
      hooksecurefunc(original,method,function(_,value)
        if owner.active and not pcall(copy[method],copy,value) then copy[method](copy,method=="SetText" and "" or nil) end
      end)
    end
  end
  source:HookScript("OnShow",function() C:SyncTargetCastValues(owner) end)
  source:HookScript("OnHide",function() if owner.active then bar:Hide() end end)
  root:HookScript("OnHide",function() if owner.active then bar:Hide() end end)
  root:HookScript("OnShow",function()
    if K.WindowLayers:OutsideCombat() then C:ApplyTargetPosition()
    else C:SyncTargetCastValues(owner) end
  end)
  if type(source.UpdateBarFillTexture)=="function" then
    hooksecurefunc(source,"UpdateBarFillTexture",function()
      if owner.active then bar:SetStatusBarColor(unpack(owner.normalColor)) end
    end)
  end
  if type(source.HandleCastStart)=="function" then
    hooksecurefunc(source,"HandleCastStart",function()
      owner.finished=nil
      owner.interrupt=nil
      if owner.active then C:SyncTargetCastValues(owner) end
    end)
  end
  if type(source.PlayFadeAnim)=="function" then
    -- The stock fade can be skipped at alpha zero. The completion path still
    -- calls PlayFadeAnim, even if the stock bar never fires OnHide.
    hooksecurefunc(source,"PlayFadeAnim",function()
      owner.finished=true
      owner.interrupt=nil
      bar:Hide()
    end)
  end
  if type(source.PlayInterruptAnims)=="function" then
    hooksecurefunc(source,"PlayInterruptAnims",function()
      owner.finished=nil
      if not owner.active or not owner.layersSuppressed or not C:IsEnabled() or not C.db.targetPosition.enabled then return end
      bar:SetStatusBarColor(unpack(owner.interruptedColor))
      local ticket={};owner.interrupt=ticket
      local generation=K.profileGeneration
      C_Timer.After(.65,function()
        if owner.interrupt~=ticket or not owner.active or K.profileGeneration~=generation then return end
        owner.interrupt=nil
        owner.finished=true
        bar:Hide()
      end)
    end)
  end
  return owner
end

function C:ReleaseTargetCastDisplay()
  local owner=self.targetDisplay
  if not owner then return end
  owner.active=false
  owner.interrupt=nil
  owner.bar:Hide()
  local restored=self:SetTargetDrawLayers(owner,false)
  self:SetTargetNativeAlpha(owner,false)
  if restored and not owner.suppressed then self.targetDisplay=nil end
end

function C:ApplyTargetCastDisplay(source,root,left,top,scale)
  local owner=self:CreateTargetCastDisplay(source,root)
  if self.targetDisplay~=owner then
    self:ReleaseTargetCastDisplay()
    if self.targetDisplay then return false end
    self.targetDisplay=owner
  end
  if not owner.suppressed then owner.nativeAlpha=call(source.GetAlpha,source) or 1 end
  local db=self:GetDB()
  local style=db.targetStyle
  local art=style.appearance
  local bar=owner.bar
  local icon=style.icon
  local width=math.max(1,art.width-(icon.enabled and icon.size+2 or 0))
  owner.normalColor,owner.interruptedColor=art.barColor,art.interruptedColor
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left/scale,top/scale)
  bar:SetScale(scale)
  bar:SetSize(width,art.height)
  bar:SetStatusBarTexture(self.textures[art.texture])
  bar:SetStatusBarColor(unpack(art.barColor))
  owner.background:SetVertexColor(unpack(art.backgroundColor))
  local iconLeft=icon.position=="left"
  owner.icon:ClearAllPoints();owner.icon:SetPoint(iconLeft and "RIGHT" or "LEFT",bar,iconLeft and "LEFT" or "RIGHT",iconLeft and -2 or 2,0)
  owner.icon:SetSize(icon.size,icon.size);owner.icon:SetShown(icon.enabled and source.Icon~=nil)
  local function text(region,settings,available,fraction)
    self:AnchorText(region,settings,bar)
    region:SetWidth(math.max(1,width*fraction))
    region:SetShown(settings.enabled and available)
  end
  text(owner.name,style.spellName,source.Text~=nil,.65)
  text(owner.time,db.castTime,source.CastTimeText~=nil,.3)
  pcall(bar.SetAlpha,bar,owner.nativeAlpha)
  owner.active=true
  self:SyncTargetCastValues(owner)
  return owner.valuesReady==true and owner.layersSuppressed==true and owner.suppressed==true
end
