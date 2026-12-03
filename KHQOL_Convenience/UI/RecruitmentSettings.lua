local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local W=P.whispers
local UI,H=K.UI,K.UI.Theme
local function message(why) if why then K.modules.generalConvenience:Message(why) end end
-- Match the prior message width while removing only unused action-column
-- space. Geometry revision is persisted once, so reopen/reload cannot shrink it.
function W:CompactDesignWidth(font)
  local previous=math.max(120,860/font-48-98-160-204-24)*2/3
  return (48+98+160+previous+156+26)*font
end
function W:CompactWindowGeometry(cfg)
  local p=cfg.whisperWindow
  if p.layoutRevision==1 then return end
  local font=math.max(14,math.min(20,cfg.fontSize))/17
  local width=math.max(620,p.width);local height=math.max(300,p.height)
  local scale=math.max(.5,math.min(1,width/860,height/380))*font
  local message=math.max(120,width/scale-48-98-160-204-24)*2/3
  p.width=math.max(500,(48+98+160+message+156+26)*scale)
  local anchor=.5
  if P:Text(p.point) and p.point:find("LEFT",1,true) then anchor=0
  elseif P:Text(p.point) and p.point:find("RIGHT",1,true) then anchor=1 end
  if K.IsPublicNumber(p.x) then p.x=p.x-(width-p.width)*anchor end
  p.layoutRevision=1
  K.PositionStore:Committed()
end
function W:LayoutWindow()
  local f=self.frame;if not f then return end
  local open=f.side and f.side:IsShown()
  local logicalExtra=open and 360 or 0
  local font=math.max(14,math.min(20,P:DB().fontSize))/17
  local fit=math.min(1,f:GetWidth()/(self:CompactDesignWidth(font)+logicalExtra*font),f:GetHeight()/468)
  local scale=math.max(.5,fit)*font
  f.uiScale=scale;f.layoutExpansion=open and 360*scale or nil
  local chrome=math.max(0,42*(1-scale))
  f.body:ClearAllPoints();f.body:SetPoint("TOPLEFT",f,"TOPLEFT",0,-chrome)
  f.body:SetScale(scale);f.body:SetSize(f:GetWidth()/scale,(f:GetHeight()-chrome)/scale)
  local main=f.body:GetWidth()-logicalExtra
  f.header:ClearAllPoints();f.header:SetPoint("TOPLEFT",14,-191);f.header:SetPoint("TOPRIGHT",-34-logicalExtra,-191)
  f.scroll:ClearAllPoints();f.scroll:SetPoint("TOPLEFT",f.header,"BOTTOMLEFT",0,-3);f.scroll:SetPoint("BOTTOMRIGHT",-34-logicalExtra,55)
  f.settings:ClearAllPoints();f.settings:SetPoint("TOPRIGHT",-14-logicalExtra,-130)
  if f.adEdit then
    f.adEdit:ClearAllPoints();f.adEdit:SetPoint("TOPLEFT",14,-42);f.adEdit:SetWidth(math.max(220,main-280))
    f.adDivider:SetWidth(main-28);f.adNotice:SetWidth(math.max(160,main-228))
    f.adKeybind:ClearAllPoints();f.adKeybind:SetPoint("TOPRIGHT",-14-logicalExtra,-80)
    f.adPlaceholder:SetWidth(math.max(70,f.adEdit:GetWidth()-148))
  end
  self:ApplyBackground()
  f.statusRow:SetWidth(math.max(100,main-28))
  if f.hint then f.hint:SetWidth(math.max(100,main-28)) end
  if f.title then f.title:SetFont(UI:Font(),H.SectionFontSize*scale,"") end
  if f.SetResizeBounds then f:SetResizeBounds(500+(f.layoutExpansion or 0),300,1250+(f.layoutExpansion or 0),850) end
  self:RefreshRecruitmentSurfaces()
end
-- Recompute the existing shared one-physical-pixel skin only after scale
-- changes. This walks this window's owned children, never global UI frames.
function W:RefreshRecruitmentSurfaces()
  local f=self.frame;if not f then return end
  local scale=P:Read(f.body.GetEffectiveScale,f.body)
  if not P:Number(scale) or scale<=0 then scale=f.uiScale end
  if f.surfaceScale==scale then return end
  f.surfaceScale=scale
  local function refresh(owner)
    UI:RefreshSurface(owner)
    for _,child in ipairs({owner:GetChildren()}) do refresh(child) end
  end
  refresh(f.body)
end
function W:ApplyBackground()
  local f=self.frame;if not f then return end
  local alpha=P:DB().backgroundAlpha
  alpha=P:Number(alpha) and math.max(0,math.min(1,alpha)) or .8
  if f.backgroundPaint~=alpha then
    f.backgroundPaint=alpha;f:SetBackdropColor(H.Background[1],H.Background[2],H.Background[3],alpha)
    if f.side then f.side:SetBackdropColor(H.Background[1],H.Background[2],H.Background[3],0) end
  end
end
function W:SetBackgroundAlpha(value)
  if not P:Number(value) then return end
  P:DB().backgroundAlpha=math.max(0,math.min(1,value));P:Changed();self:ApplyBackground()
end
function W:CreateInlineSettings()
  local f=self.frame;if f.side then return end
  local side=CreateFrame("Frame",nil,f.body,"BackdropTemplate");f.side=side;UI:Surface(side)
  side:SetWidth(350);side:SetPoint("TOPRIGHT",f.body,"TOPRIGHT",-10,-42);side:SetPoint("BOTTOMRIGHT",f.body,"BOTTOMRIGHT",-10,10)
  UI:CreateLabel(side,"필터 설정",12,-12,15)
  local opacityLabel=UI:CreateLabel(side,"투명도",112,-12,13);opacityLabel:SetWidth(54)
  local opacity=UI:CreateSlider(side,"",nil,174,12,0,100,1,
    function() local a=P:DB().backgroundAlpha;return math.floor(math.max(0,math.min(1,P:Number(a) and a or .8))*100+.5) end,function(v) if P:Number(v) then W:SetBackgroundAlpha(v/100) end end,tostring)
  if opacity.FitSlider then opacity:FitSlider(164,60,44) end;f.opacity=opacity
  f.opacityLabel=opacityLabel
  local scroll=CreateFrame("ScrollFrame",nil,side,"UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT",10,-54);scroll:SetPoint("BOTTOMRIGHT",-28,10)
  local body=CreateFrame("Frame",nil,scroll);body:SetSize(310,500);scroll:SetScrollChild(body);side.body=body
  local channel=CreateFrame("Frame",nil,body);channel:SetWidth(310);channel:SetPoint("TOPLEFT",0,0);f.channels=channel
  f.channelGroup=UI:CreateSettingsAccordion(channel,"발송 채널 선택","recruitment/channel-list",function() W:LayoutInlineSettings() end,nil,true)
  f.channelGroup.row:SetPoint("TOPLEFT",channel,"TOPLEFT",0,0)
  f.channelGroup.row:SetWidth(170);f.channelGroup:SetOptionCount(2)
  local reload=P:Button(channel,"채널 새로고침",130,function() W:RefreshBroadcastChannels() end);reload:SetPoint("TOPRIGHT",0,0)
  f.channelErrorLabel=UI:CreateLabel(channel,"",0,-38,13);f.channelErrorLabel:SetWidth(300);f.channelErrorLabel:SetWordWrap(true);f.channelErrorLabel:SetTextColor(1,.5,.3)
  f.channelPool={}
  for i=1,20 do
    local c;c=UI:CreateCheckbox(channel,"",0,-38-(i-1)*30,function() return c and c.channelName and W.broadcast:DB().channels[c.channelName]==true or false end,
      function(v) if c.channelName then W.broadcast:SetChannel(c.channelName,v);W:RefreshBroadcastChannels() end end)
    c.text:SetWidth(265);c.text:SetFont(UI:Font(),13,"");c.text:SetWordWrap(false);c.khqolBroadcastChannel=true
    f.channelPool[i]=c;c:Hide()
  end
  local fields=CreateFrame("Frame",nil,body);f.filterFields=fields;fields:SetSize(310,470)
  UI:CreateLabel(fields,"단어 필터 (쉼표로 구분)",0,0,15)
  local words=UI:CreateEditBox(fields,0,-25,308,function() return P:DB().wordFilter end,function(v) local ok,why=P:SetWordFilter(v);if not ok then message(why) end end)
  words:SetTextInsets(6,32,0,0);words:SetMaxLetters(1024);f.words=words
  -- Cancel the focused draft before Changed() refreshes the bound editor.
  -- A sibling overlay keeps the delete control above the native edit field.
  local wordControls=CreateFrame("Frame",nil,fields);wordControls:SetAllPoints(words)
  wordControls:SetFrameLevel(words:GetFrameLevel()+2);wordControls:EnableMouse(false)
  local clear=P:Button(wordControls,"X",26,function()
    if words.CancelEdit then words:CancelEdit() else words:SetText("");words:ClearFocus() end
    P:SetWordFilter("");words:SetText("");words:Refresh()
  end)
  clear:SetHeight(words:GetHeight());clear:SetPoint("RIGHT",words,"RIGHT",0,0);f.wordClear=clear
  UI:CreateLabel(fields,"직업 필터 · 미선택 시 전체",0,-72,15)
  for i,option in ipairs(self:ClassOptions()) do
    local id=option.value
    local c=UI:CreateCheckbox(fields,option.text,((i-1)%3)*104,-102-math.floor((i-1)/3)*32,
      function() return P:DB().classes[id]==true end,function(v) P:DB().classes[id]=v;P:Changed() end)
    c.text:SetWidth(68);c.text:SetFont(UI:Font(),13,"");c.text:SetWordWrap(false)
  end
  UI:CreateLabel(fields,"거절 메시지",0,-218,15)
  local reject=UI:CreateEditBox(fields,0,-244,308,function() return P:DB().rejectMessage end,function(v) local ok,why=P:SetRejectMessage(v);if not ok then message(why) end end);reject:SetMaxLetters(1024)
  local slider,box=UI:CreateSlider(fields,"표시 인원 (10~80명)",nil,0,-300,10,80,1,
    function() return W:GetDisplayLimit() end,function(v) W:SetDisplayLimit(v) end,tostring)
  if slider.FitSlider then slider:FitSlider(308,160,64) end;f.sideLimit=slider;f.limit=box
  f.backgroundPaint=nil;self:ApplyBackground();self:RefreshBroadcastChannels();side:Hide()
end
function W:LayoutInlineSettings()
  local f=self.frame;if not f or not f.channelGroup then return end
  local expanded=f.channelGroup:IsExpanded()
  local count=f.channelCount or 0
  for i,c in ipairs(f.channelPool) do c:SetShown(expanded and i<=count and c.channelName~=nil) end
  f.channelErrorLabel:SetText(f.channelError or (count==0 and "참가 중인 발송 채널이 없습니다." or ""))
  f.channelErrorLabel:SetShown(expanded and count==0)
  local height=expanded and 40+math.max(1,count)*30 or 32
  f.channels:SetHeight(height);f.filterFields:ClearAllPoints();f.filterFields:SetPoint("TOPLEFT",f.side.body,"TOPLEFT",0,-height-16)
  f.side.body:SetHeight(height+16+370)
end
function W:ToggleInlineSettings(force)
  local f=self.frame;if not f then return end
  self:CreateInlineSettings()
  local open=force
  if open==nil then open=not f.side:IsShown() end
  if open==f.side:IsShown() then return end
  if not open and UI.CancelInputs then UI:CancelInputs(f.side) end
  local before=f.layoutExpansion or 0
  local left,top=P:Read(f.GetLeft,f),P:Read(f.GetTop,f)
  local scale=P:Read(f.GetEffectiveScale,f);local parentScale=P:Read(UIParent.GetEffectiveScale,UIParent)
  if K.IsPublicNumber(left) and K.IsPublicNumber(top) and P:Number(scale) and P:Number(parentScale) and parentScale>0 then
    f:ClearAllPoints();f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left*scale/parentScale,top*scale/parentScale)
  end
  f.layoutExpansion=open and 360*(f.uiScale or 1) or nil
  local extra=f.layoutExpansion or 0
  if f.SetResizeBounds then f:SetResizeBounds(500+extra,300,1250+extra,850) end
  f:SetWidth(math.max(500,f:GetWidth()-before)+extra);f.side:SetShown(open)
  self:LayoutWindow();self:QueueRefresh()
  if open then self:RefreshBroadcastChannels() end
end

function W:CreateBroadcastBar(body)
  local f=self.frame;local B=self.broadcast
  f.adToggle=P:Button(body,"모집 중단",110,function() B:Toggle();W:RefreshBroadcast() end)
  -- This field is a runtime draft while invalid; only validated text is saved.
  local edit=CreateFrame("EditBox",nil,body,"InputBoxTemplate,BackdropTemplate");f.adEdit=edit
  -- Match the shared settings editor: remove native round slices, then use
  -- the common rectangular surface and focus color without changing input.
  for _,region in ipairs({edit:GetRegions()}) do if region:GetObjectType()=="Texture" then region:SetAlpha(0) end end
  UI:Surface(edit)
  edit:HookScript("OnEditFocusGained",function() edit:SetBackdropBorderColor(unpack(H.FocusAccent)) end)
  edit:HookScript("OnEditFocusLost",function() edit:SetBackdropBorderColor(unpack(H.Border)) end)
  edit:SetAutoFocus(false);edit:SetMultiLine(false);edit:SetMaxBytes(255)
  edit:SetFont(UI:Font(),H.LabelFontSize,"");edit:SetTextColor(unpack(H.TextPrimary));edit:SetJustifyV("MIDDLE")
  edit:SetSize(420,32);edit:SetPoint("TOPLEFT",14,-42)
  f.adToggle:ClearAllPoints();f.adToggle:SetPoint("LEFT",edit,"RIGHT",8,0)
  edit:SetTextInsets(6,132,2,2)
  edit:SetScript("OnTextChanged",function(box)
    if f.syncBroadcast then return end
    local text=box:GetText();if not P:Text(text) then return end
    B.draft=text;B:Stop("메시지 수정 · 모집 버튼을 눌러 시작하세요.")
    local clean,why=B:Message(text)
    if clean then B:DB().message=clean end
    f.adError=why;W:RefreshBroadcast()
  end)
  edit:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
  edit:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
  -- Keep controls visually inside the editor but outside EditBox's native
  -- text clipping. Their background/edges sit above the field and cannot
  -- be cut by its caret/text rendering rectangle.
  local controls=CreateFrame("Frame",nil,body);f.adControls=controls
  controls:SetAllPoints(edit);controls:SetFrameLevel(edit:GetFrameLevel()+2);controls:EnableMouse(false)
  f.adCount=UI:CreateLabel(controls,"0/60 자",0,0,13);f.adCount:ClearAllPoints();f.adCount:SetPoint("RIGHT",edit,"RIGHT",-56,0);f.adCount:SetWidth(76)
  f.adClear=P:Button(controls,"삭제",42,function() B.draft=nil;B:SetMessage("");f.adError=nil;W:RefreshBroadcast() end)
  f.adClear:GetFontString():SetFont(UI:Font(),12,"");f.adClear:SetHeight(24)
  f.adClear:SetPoint("RIGHT",edit,"RIGHT",-6,0)
  -- Only the recruitment toggle owns this tooltip. The text/delete controls
  -- have no tooltip and deletion uses a word distinct from the window's X.
  f.adToggle:HookScript("OnEnter",function(r)
    GameTooltip:SetOwner(r,"ANCHOR_BOTTOM");GameTooltip:SetText("파티 모집 메시지 발송")
    GameTooltip:AddLine(f.adError or B.status or "메시지·채널을 설정하고 모집 시작",1,1,1,true)
    GameTooltip:AddLine("시작: 첫 발송 요청 + 귓속말 수집. 중단: 둘 다 중지.",1,1,1,true)
    GameTooltip:AddLine("버튼 또는 설정한 모집글 발송 단축키로 직접 전송하세요.",1,1,1,true);GameTooltip:Show()
  end)
  f.adToggle:HookScript("OnLeave",function() GameTooltip:Hide();GameTooltip:ClearLines() end)
  f.adSend=P:Button(body,"모집글 발송",126,function() B:SendFromClick();W:RefreshBroadcast() end,function() return B.active and B.due end)
  f.adSend:SetPoint("LEFT",f.adToggle,"RIGHT",8,0)
  self:CreateRecruitmentKeybind(body)
  f.adNotice=UI:CreateLabel(body,"주기 후 직접 발송",0,0,12);f.adNotice:ClearAllPoints()
  f.adNotice:SetPoint("TOPLEFT",body,"TOPLEFT",14,-80);f.adNotice:SetWidth(480);f.adNotice:SetWordWrap(true);f.adNotice:SetMaxLines(2);f.adNotice:SetHeight(28)
  f.adPlaceholder=UI:CreateLabel(controls,"여기에 파티 모집글 작성",0,0,H.LabelFontSize)
  f.adPlaceholder:ClearAllPoints();f.adPlaceholder:SetPoint("LEFT",edit,"LEFT",6,0);f.adPlaceholder:SetTextColor(.55,.55,.55)
  edit:HookScript("OnEditFocusGained",function() W:RefreshBroadcast() end);edit:HookScript("OnEditFocusLost",function() W:RefreshBroadcast() end)
  local line=body:CreateTexture(nil,"ARTWORK");f.adDivider=line
  line:SetColorTexture(.4,.4,.4,.7);line:SetPoint("TOPLEFT",14,-114);line:SetSize(650,1)
end
function W:RefreshBroadcast()
  local f=self.frame;if not f or not f.adEdit then return end
  local B=self.broadcast
  local value=B.draft~=nil and B.draft or B:DB().message
  f.syncBroadcast=true
  if f.adEdit:GetText()~=value then f.adEdit:SetText(value) end
  f.syncBroadcast=nil
  f.adPlaceholder:SetShown(value=="" and not f.adEdit:HasFocus())
  local count=B:Count(value)
  f.adCount:SetText((count or "?").."/60 자")
  f.adCount:SetTextColor(unpack(count and count<=60 and {1,1,1} or {1,.3,.3}))
  f.adToggle:SetText(B.active and "모집 시작" or "모집 중단")
  UI:SetButtonSelected(f.adToggle,B.active)
  f.adSend:Refresh();UI:SetButtonSelected(f.adSend,B.active and B.due)
  f.adNotice:SetText(B.active and "모집 중 · 메시지 발송 버튼 또는 단축키로 직접 보낼 수 있습니다." or "모집 중단 상태 · 버튼을 누르면 메시지 발송 및 귓속말 수집을 시작합니다.")
end
function W:RefreshBroadcastChannels()
  local f=self.frame;if not f or not f.channelPool then return end
  local B=self.broadcast;local channels,why=B:Channels();local list,seen={},{}
  for _,c in ipairs(channels or {}) do list[#list+1]=c;seen[c.name]=true end
  for name,selected in pairs(B:DB().channels) do
    if P:Text(name) and selected==true and not seen[name] and not B:IsExcludedChannel(name) then list[#list+1]={name=name,disabled=true} end
  end
  table.sort(list,function(a,b)
    local sa,sb=B:DB().channels[a.name]==true,B:DB().channels[b.name]==true
    if sa~=sb then return sa end
    return a.name<b.name
  end)
  f.channelError=why
  for i,c in ipairs(f.channelPool) do
    c.channelName=nil;c:Hide();local channel=list[i]
    if channel then
      c.channelName=channel.name;c.text:SetText(P:Literal(channel.name)..(channel.disabled and " (이용 불가)" or ""));c:Refresh();c:Show()
    end
  end
  f.channelCount=math.min(20,#list);self:LayoutInlineSettings()
end

