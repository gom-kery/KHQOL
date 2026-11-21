-- Settings surfaces, typography and captions. Public UI methods stay unchanged.
local _, KHQOL = ...
local UI=KHQOL.UI
local T=UI.Theme
function UI:Font() return KHQOL.FONT_PATH or STANDARD_TEXT_FONT end
function UI:RegisterCaption(parent, region, size)
  self:RegisterRefreshParent(parent)
  parent.uiCaptions=parent.uiCaptions or {}
  local caption={region=region,text=region:GetText() or "",size=size}
  table.insert(parent.uiCaptions,caption)
  -- Keep dynamic row names/descriptions, including intentional empty text.
  hooksecurefunc(region,"SetText",function(_,text) caption.text=text or "" end)
end
function UI:CreateLabel(parent, text, x, y, size)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", x or 0, y or 0); fs:SetFont(self:Font(), size or T.LabelFontSize, "")
  fs:SetTextColor(unpack(T.TextPrimary)); fs:SetJustifyH("LEFT"); fs:SetWordWrap(true); fs:SetText(self.DisplayText and self:DisplayText(parent,text or "") or text or "")
  fs:SetWidth(math.max(40, (parent:GetWidth() > 0 and parent:GetWidth() or T.ContentWidth) - (x or 0)))
  self:RegisterCaption(parent,fs,size or T.LabelFontSize)
  return fs
end
function UI:CreateDescription(parent, text, x, y)
  local fs = self:CreateLabel(parent, text, x, y, T.DescriptionFontSize)
  fs:SetTextColor(unpack(T.TextSecondary)); fs:SetWordWrap(true); return fs
end
function UI:CreateDivider(parent, y)
  local line = parent:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(unpack(T.Divider)); line:SetPoint("TOPLEFT", 0, y)
  line:SetPoint("TOPRIGHT", 0, y); line:SetHeight(1); return line
end
function UI:CreateSection(parent, text, y)
  y = y - T.SectionGap
  local fs = self:CreateLabel(parent, text, 0, y, T.SectionFontSize)
  fs:SetTextColor(unpack(T.TextPrimary))
  return y - 36
end
function UI:LayoutPageIntro(parent)
  local intro=parent.khqolPageIntro;if not intro then return -34 end
  local compact=intro.compactDescriptions==true
  local empty=(intro.description:GetText() or "")=="" and not intro.toggle and not intro.info
  intro.description:SetShown(not compact and not empty);intro.divider:SetShown(not compact and not empty)
  if compact or empty then return 0 end
  local width=parent:GetWidth()>0 and parent:GetWidth() or T.ContentWidth
  intro.description:SetWidth(math.max(80,width-(intro.toggle and 124 or intro.info and T.ButtonHeight+T.RowGap or 0)))
  local height=math.max(34,intro.description:GetStringHeight()+14)
  intro.divider:ClearAllPoints();intro.divider:SetPoint("TOPLEFT",0,-height);intro.divider:SetWidth(width)
  if intro.toggle then intro.toggle:ClearAllPoints();intro.toggle:SetPoint("TOPLEFT",width-108,0) end
  if intro.info then intro.info:ClearAllPoints();intro.info:SetPoint("TOPRIGHT",parent,"TOPRIGHT",0,0) end
  return -height
end
function UI:CreatePage(parent,title,description,getter,setter)
  local intro={description=self:CreateDescription(parent,description,0,-6)}
  parent.khqolPageIntro=intro
  if getter and setter then
    intro.toggle=self:CreateCheckbox(parent,"모듈 사용",0,0,getter,setter)
    intro.toggle.text:SetWidth(76);intro.toggle.ignoreModuleEnabled=true;intro.toggle:Refresh()
  end
  intro.divider=self:CreateDivider(parent,-34)
  return self:LayoutPageIntro(parent),intro.toggle
end
-- These skins are used only by settings controls and the position editor.
function UI:RefreshSurface(frame)
  if not frame.khqolSurface then return end
  local scale=KHQOL.PublicCall(frame.GetEffectiveScale,frame)
  local edge=1
  if KHQOL.IsPublicNumber(scale) and scale>0 and PixelUtil and type(PixelUtil.GetNearestPixelSize)=="function" then
    local value=KHQOL.PublicCall(PixelUtil.GetNearestPixelSize,1,scale,1)
    if KHQOL.IsPublicNumber(value) and value>0 then edge=value end
  end
  if frame.khqolSurfaceEdge~=edge then
    local r,g,b,a=KHQOL.PublicCall(frame.GetBackdropColor,frame)
    local br,bg,bb,ba=KHQOL.PublicCall(frame.GetBackdropBorderColor,frame)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=edge,tileEdge=false})
    if KHQOL.IsPublicNumber(r) and KHQOL.IsPublicNumber(g) and KHQOL.IsPublicNumber(b) and KHQOL.IsPublicNumber(a) then frame:SetBackdropColor(r,g,b,a) end
    if KHQOL.IsPublicNumber(br) and KHQOL.IsPublicNumber(bg) and KHQOL.IsPublicNumber(bb) and KHQOL.IsPublicNumber(ba) then frame:SetBackdropBorderColor(br,bg,bb,ba) end
    frame.khqolSurfaceEdge=edge
  end
  -- Independent vertex snapping can collapse a subpixel edge at fractional
  -- window scales. Keep each owned border at least one physical pixel wide.
  for _,name in ipairs({"TopLeftCorner","TopRightCorner","BottomLeftCorner","BottomRightCorner","TopEdge","BottomEdge","LeftEdge","RightEdge"}) do
    local piece=frame[name]
    if piece then
      if type(piece.SetSnapToPixelGrid)=="function" then piece:SetSnapToPixelGrid(false) end
      if type(piece.SetTexelSnappingBias)=="function" then piece:SetTexelSnappingBias(0) end
    end
  end
end
function UI:Surface(frame, opacity)
  if not frame.SetBackdrop and Mixin and BackdropTemplateMixin then Mixin(frame,BackdropTemplateMixin) end
  if not frame.SetBackdrop then return end
  if not frame.khqolSurface then
    frame.khqolSurface=true
    frame:HookScript("OnShow",function() UI:RefreshSurface(frame) end)
  end
  self:RefreshSurface(frame)
  frame:SetBackdropColor(T.Background[1],T.Background[2],T.Background[3],opacity or .98)
  frame:SetBackdropBorderColor(unpack(T.Border))
end
function UI:GetButtonFonts()
  if not self.buttonFonts then
    self.buttonFonts={}
    for key,color in pairs({Normal=T.TextPrimary,Highlight=T.Accent,Disabled=T.Disabled}) do
      local font=CreateFont("KHQOLSettingsButton"..key)
      font:SetFont(self:Font(),T.LabelFontSize,""); font:SetTextColor(unpack(color))
      self.buttonFonts[key]=font
    end
  end
  return self.buttonFonts
end
function UI:UpdateButtonSkin(button)
  local enabled=button:IsEnabled()
  local selected=button.khqolSelected
  local fill=not enabled and T.ButtonDisabled or button.khqolPressed and T.ButtonPushed
    or selected and T.ButtonSelected or button.khqolHovered and T.ButtonHover or T.ButtonBackground
  local border=not enabled and T.Border or button.khqolPressed and T.PushedBorder
    or selected and T.FocusAccent or button.khqolHovered and T.HoverBorder or T.Border
  button:SetBackdropColor(unpack(fill)); button:SetBackdropBorderColor(unpack(border))
  local color=not enabled and T.Disabled or selected and T.FocusAccent or T.TextPrimary
  button:GetFontString():SetTextColor(unpack(color))
end
function UI:SetButtonSelected(button,selected)
  button.khqolSelected=selected and true or false
  self:UpdateButtonSkin(button)
end
function UI:SkinButton(button)
  self:RegisterRefreshParent(button)
  if button.khqolSkinned then return end
  button.khqolSkinned=true
  -- Plain KHQOL-owned buttons deliberately inherit no UIPanel red slices or scripts.
  local fs=button:CreateFontString(nil,"OVERLAY")
  fs:SetFont(self:Font(),T.LabelFontSize,""); fs:SetPoint("CENTER")
  button:SetFontString(fs)
  local fonts=self:GetButtonFonts()
  button:SetNormalFontObject(fonts.Normal); button:SetHighlightFontObject(fonts.Highlight)
  button:SetDisabledFontObject(fonts.Disabled)
  button:SetNormalTexture(""); button:SetPushedTexture(""); button:SetDisabledTexture("")
  self:Surface(button,.96)
  button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
  local highlight=button:GetHighlightTexture()
  if highlight then highlight:ClearAllPoints(); highlight:SetAllPoints(button); highlight:SetVertexColor(unpack(T.Highlight)) end
  button:HookScript("OnEnter",function(self) self.khqolHovered=true; UI:UpdateButtonSkin(self) end)
  button:HookScript("OnLeave",function(self) self.khqolHovered=false; self.khqolPressed=false; UI:UpdateButtonSkin(self) end)
  button:HookScript("OnMouseDown",function(self) self.khqolPressed=self:IsEnabled(); UI:UpdateButtonSkin(self) end)
  button:HookScript("OnMouseUp",function(self) self.khqolPressed=false; UI:UpdateButtonSkin(self) end)
  button:HookScript("OnShow",function(self) self.khqolHovered=false; self.khqolPressed=false; UI:UpdateButtonSkin(self) end)
  button:HookScript("OnEnable",function(self) UI:UpdateButtonSkin(self) end)
  button:HookScript("OnDisable",function(self) self.khqolHovered=false; self.khqolPressed=false; UI:UpdateButtonSkin(self) end)
  self:UpdateButtonSkin(button)
end
function UI:CellBackground(parent,x,y,width,height)
  local bg=parent:CreateTexture(nil,"BACKGROUND"); bg:SetPoint("TOPLEFT",x-4,y+5)
  bg:SetSize(width+8,height-3); bg:SetColorTexture(unpack(T.CellFill))
  local line=parent:CreateTexture(nil,"BACKGROUND"); line:SetPoint("TOPLEFT",x,y-height+6)
  line:SetSize(width,1); line:SetColorTexture(unpack(T.CellLine))
end
function UI:MeasureButtonText(button,text)
  local measure=button.khqolWidthMeasure
  if not measure then
    measure=button:CreateFontString(nil,"OVERLAY");measure:SetWordWrap(false);measure:Hide()
    button.khqolWidthMeasure=measure
  end
  measure:SetFont(button:GetFontString():GetFont());measure:SetText(text or "")
  return math.ceil(measure:GetStringWidth())
end
