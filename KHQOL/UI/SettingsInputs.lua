-- Color transactions and editable drafts; no independent state or lifecycle.
local _, KHQOL = ...
local UI=KHQOL.UI
local T=UI.Theme
local D=KHQOL.UsageDiagnostics
function UI:OpenColorPicker(getter, setter, refresh, captureRestore, supportsOpacity, usageControl)
  local picker = ColorPickerFrame; if not picker or not picker.GetColorRGB then return end
  local r, g, b, a = getter(); a = a or 1
  local restore = captureRestore and captureRestore(); local initializing = true
  UI:CloseColorPicker();UI.ownsColorPicker=true
  local token=UI.colorGeneration
  local generation=KHQOL.profileGeneration
  local function apply()
    if initializing or token~=UI.colorGeneration or generation~=KHQOL.profileGeneration then return end
    local nr, ng, nb = picker:GetColorRGB(); local alpha = a
    if supportsOpacity then
      if picker.GetColorAlpha then alpha = picker:GetColorAlpha()
      elseif OpacitySliderFrame then alpha = 1 - OpacitySliderFrame:GetValue() end
      alpha = math.max(0, math.min(1, alpha))
      setter(nr, ng, nb, alpha)
    else setter(nr, ng, nb) end
    if refresh then refresh() end
  end
  local function cancel()
    if token~=UI.colorGeneration or generation~=KHQOL.profileGeneration then return end
    D:ColorCancel(usageControl)
    if restore then restore() elseif supportsOpacity then setter(r,g,b,a) else setter(r,g,b) end
    if refresh then refresh() end
  end
  picker:Hide()
  if picker.SetupColorPickerAndShow then
    picker:SetupColorPickerAndShow({r=r,g=g,b=b,opacity=a,hasOpacity=supportsOpacity and true or false,swatchFunc=apply,opacityFunc=supportsOpacity and apply or nil,cancelFunc=cancel})
  elseif picker.SetColorRGB then
    picker.func=nil; picker.swatchFunc=nil; picker.opacityFunc=nil; picker.cancelFunc=nil
    picker.hasOpacity=supportsOpacity and true or false; picker.opacity=1-a; picker.previousValues={r=r,g=g,b=b,a=a}
    picker:SetColorRGB(r,g,b); if supportsOpacity and OpacitySliderFrame then OpacitySliderFrame:SetValue(1-a) end
    picker.func=apply; picker.swatchFunc=apply; picker.opacityFunc=supportsOpacity and apply or nil; picker.cancelFunc=cancel; picker:Show()
  end
  initializing = false
  D:ColorOpen(usageControl,picker)
end
function UI:CreateColorPicker(parent, title, x, y, getter, setter, enabled, captureRestore, supportsOpacity)
  local titleLabel = self:CreateLabel(parent, title, x, y)
  local b
  b = self:CreateButton(parent, "변경", x, y-24, 150, function()
    UI:OpenColorPicker(getter, setter, function() UI:Changed(parent) end, captureRestore, supportsOpacity, b)
  end, enabled)
  b.swatch = b:CreateTexture(nil, "OVERLAY"); b.swatch:SetSize(18, 18); b.swatch:SetPoint("LEFT", 8, 0)
  titleLabel:SetWidth((T.ContentWidth-T.ColumnGap)/2)
  b:SetWidth(math.ceil(b:GetFontString():GetStringWidth())+48)
  b.layoutPreferredWidth=b:GetWidth();b:GetFontString():SetWordWrap(false)
  b.navigationOnly=true -- Only picker callbacks commit a selected color.
  b:GetFontString():ClearAllPoints(); b:GetFontString():SetPoint("LEFT", 32, 0); b:GetFontString():SetPoint("RIGHT", -8, 0)
  b.Refresh = function()
    local r,g,bl = getter(); b.swatch:SetColorTexture(r,g,bl,1); UI:ApplyAvailability(b, enabled, {titleLabel})
  end
  b:Refresh(); return b
end
function UI:RegisterDraft(parent,cancel)
  self.draftEditors=self.draftEditors or setmetatable({}, {__mode="k"})
  self.draftEditors[parent]=cancel
end
function UI:CancelDrafts()
  for _,cancel in pairs(self.draftEditors or {}) do cancel() end
end
function UI:CloseColorPicker()
  D:CloseColor()
  self.colorGeneration=(self.colorGeneration or 0)+1
  if self.ownsColorPicker and ColorPickerFrame then ColorPickerFrame:Hide() end
  self.ownsColorPicker=nil
end
function UI:CancelInputs(parent)
  for box in pairs(self.editInputs or {}) do
    local ancestor=box; local included=not parent
    for _=1,64 do
      if ancestor==parent then included=true; break end
      if not ancestor or ancestor==UIParent then break end
      ancestor=ancestor:GetParent()
    end
    if included and box.CancelEdit then box:CancelEdit() end
  end
end
function UI:BindInput(box,parent,restore,commit)
  self.editInputs=self.editInputs or setmetatable({}, {__mode="k"})
  self.editInputs[box]=true
  function box:CancelEdit()
    D:Cancel(self.usageOwner or self)
    self.editStarted=nil;self.cancelFocus=true; self:ClearFocus(); restore(); self.cancelFocus=nil
  end
  box:SetScript("OnEditFocusGained",function(self)
    self.editGeneration=KHQOL.profileGeneration;self.editStarted=true; self:HighlightText();D:Begin(self.usageOwner or self,"input")
  end)
  local function apply()
    if box.cancelFocus then return end
    local editStarted=box.editStarted;box.editStarted=nil
    if editStarted and box.editGeneration~=KHQOL.profileGeneration then D:Cancel(box.usageOwner or box);restore();return end
    commit(); restore();D:Finish(box.usageOwner or box)
  end
  box:SetScript("OnEnterPressed",function(self) apply(); self.cancelFocus=true;self:ClearFocus();self.cancelFocus=nil end)
  box:SetScript("OnEscapePressed",function(self) self:CancelEdit() end)
  box:SetScript("OnEditFocusLost",apply)
  box:HookScript("OnHide",function(self) self:CancelEdit() end)
  UI:AttachTooltip(box,"입력 확정","Enter 또는 다른 항목 클릭: 적용. ESC·창 닫기·프로필 전환: 미확정 입력 취소.")
  if box.SetBackdropBorderColor then
    box:HookScript("OnEditFocusGained",function() box:SetBackdropBorderColor(unpack(T.FocusAccent)) end)
    box:HookScript("OnEditFocusLost",function() box:SetBackdropBorderColor(unpack(T.Border)) end)
  end
end
function UI:CreateEditBox(parent, x, y, width, getter, setter, enabled)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate,BackdropTemplate")
  box:SetSize(width or T.DropdownWidth, T.EditBoxHeight); box:SetPoint("TOPLEFT", x, y)
  for _,region in ipairs({box:GetRegions()}) do if region:GetObjectType()=="Texture" then region:SetAlpha(0) end end
  UI:Surface(box)
  box:HookScript("OnEditFocusGained",function() box:SetBackdropBorderColor(unpack(T.FocusAccent)) end)
  box:HookScript("OnEditFocusLost",function() box:SetBackdropBorderColor(unpack(T.Border)) end)
  box:SetAutoFocus(false); box:SetFont(self:Font(), T.LabelFontSize, ""); box:SetTextInsets(8,8,0,0)
  box:SetTextColor(unpack(T.TextPrimary))
  local function restore() if getter then box:SetText(tostring(getter() or "")) end end
  if getter and setter then
    UI:BindInput(box,parent,restore,function()
      if UI:IsAvailable(box,enabled) then UI:CommitSetting(parent,setter,box:GetText()) end
    end)
  else
    -- Explicit lookup/registration fields have their own apply action.
    if getter then
      self.editInputs=self.editInputs or setmetatable({}, {__mode="k"});self.editInputs[box]=true
      function box:CancelEdit() self:ClearFocus();restore() end
      box:HookScript("OnHide",function(self) self:CancelEdit() end)
    end
    box:SetScript("OnEscapePressed",function(self) if self.CancelEdit then self:CancelEdit() else self:ClearFocus();restore() end end)
    box:SetScript("OnEnterPressed",function(self) if setter then setter(self:GetText()) end;self:ClearFocus() end)
  end
  box.Refresh = function()
    if not box:HasFocus() then restore() end
    UI:ApplyAvailability(box, enabled)
  end
  self:RegisterControl(parent, box); box:Refresh(); return box
end
