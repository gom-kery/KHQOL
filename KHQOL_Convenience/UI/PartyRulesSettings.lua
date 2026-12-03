local K=_G.KHQOL;local UI=K.UI
local P=K.modules.chatAutomation.partyRules;local A=K.modules.chatAutomation
-- Draw a local insertion marker from the client's own EditBox coordinates.
-- Never move the native cursor, replace selection handling, or estimate glyph widths.
local function attachCaret(box,panel,scroll)
  local marker=box:CreateTexture(nil,"OVERLAY",nil,7);box.presetCaret=marker
  marker:SetColorTexture(1,1,1,1);marker:SetSize(2,14);marker:SetPoint("TOPLEFT",box,"TOPLEFT",2,-2);marker:Hide()
  box:SetTextColor(1,1,1,1);box:SetHighlightColor(.35,.75,.72,.5)
  box:EnableMouse(true);box:EnableKeyboard(true)
  local function refresh()
    marker:SetShown(box:HasFocus() and box:IsVisible())
  end
  box:HookScript("OnEditFocusGained",function()
    local owner=GameTooltip:GetOwner()
    for _=1,64 do
      if not owner then break end
      if owner==panel then GameTooltip:Hide();break end
      owner=owner.GetParent and owner:GetParent()
    end
    refresh()
  end)
  box:HookScript("OnEditFocusLost",function() marker:Hide() end)
  box:HookScript("OnHide",function() marker:Hide() end)
  box:HookScript("OnCursorChanged",function(_,x,y,_,height)
    if not K.IsPublicNumber(x) or not K.IsPublicNumber(y) or not K.IsPublicNumber(height) or height<=0 then marker:Hide();return end
    marker:ClearAllPoints();marker:SetPoint("TOPLEFT",box,"TOPLEFT",x,y);marker:SetSize(2,height)
    refresh()
    if scroll and box:HasFocus() then
      local top=scroll:GetVerticalScroll() or 0;local viewport=scroll:GetHeight();local at=math.max(0,-y)
      local target=top
      if at<top then target=at elseif at+height>top+viewport then target=at+height-viewport end
      target=math.max(0,math.min(math.max(0,box:GetHeight()-viewport),target))
      if target~=top then scroll:SetVerticalScroll(target) end
    end
  end)
end
function P:BuildSettings(panel)
  self.settingsPanel=panel
  panel.khqolSuppressTooltip=true
  local b=UI:CreateBuilder(panel,0)
  b:Description("이름 최대 5글자 · 본문 전체 최대 250자 · 최대 10줄")
  b:Description("Enter로 줄바꿈해 본문만 입력하고 저장하세요.")
  b:Description("클릭 한 번에 저장된 모든 줄을 선택한 대화로 전송합니다.")
  b:Description("한글·말머리로 채팅 바이트 제한을 넘는 일반 문장은 나누어 전송합니다.")
  b:Slider("프리셋 아이콘 크기",24,64,1,function() return P:BarConfig().size end,function(v) P:BarConfig().size=v;P:RefreshBar() end)
  b:Dropdown("프리셋 아이콘 배열",{{value="horizontal",text="가로형"},{value="vertical",text="세로형"}},
    function() return P:BarConfig().layout end,function(v) P:FinishBarDrag();P:BarConfig().layout=v;P:RefreshBar() end)
  b:Checkbox("프리셋 아이콘 위치 잠금",function() return P:BarConfig().locked end,function(v) P:FinishBarDrag();P:BarConfig().locked=v;P:RefreshBar() end)
  b:Checkbox("파티·공격대 밖에서도 프리셋 아이콘 표시",function() return P:BarConfig().outsideGroup end,function(v) P:BarConfig().outsideGroup=v;P:RefreshBar() end)
  b:Description("기본은 파티장·공격대장에게 표시합니다. 밖에서도 표시를 켜면 리더 여부와 관계없이 표시합니다. 길드 문구는 길드 가입이 필요하며 파티·공격대 문구는 기존 리더 조건을 따릅니다.")
  b:Description("잠금 해제 시 이 구역에서 미리보기를 표시합니다. 미리보기 좌클릭은 전송하지 않으며 드래그로 이동합니다. 문구와 아이콘 설정은 캐릭터별로 저장합니다.")
  b:Flush()
  local host=CreateFrame("Frame",nil,panel,"BackdropTemplate");UI:Surface(host);host:SetBackdropBorderColor(.35,.58,.55,1);host:SetWidth(panel:GetWidth());host.rows={};host.drafts={}
  panel.partyRulesEditor=host
  host.khqolSection="파티 굴림 규칙";host.settingsRoute={module="convenienceParty",section="파티 굴림 규칙",scope="캐릭터별"}
  local function scope()
    local owner=A:GetCharacterData()
    if host.owner~=owner or host.generation~=K.profileGeneration then
      host.owner=owner;host.generation=K.profileGeneration;host.drafts={};host.newDraft=nil
      for _,row in ipairs(host.rows) do if row.name then row.name:ClearFocus() end;if row.body then row.body:ClearFocus() end end
    end
  end
  local function draft(row)
    scope();local key=row.entryID or "new-"..row.index
    if not host.drafts[key] then
      local e=row.entryID and P:Find(row.entryID)
      host.drafts[key]={name=e and e.name or "프리셋"..row.index,body=e and e.body or "",channel=e and e.channel or "PARTY"}
    end
    return host.drafts[key]
  end
  local function valid(row) return row.owner==A:GetCharacterData() and row.generation==K.profileGeneration end
  local function render() UI:Refresh(panel);if K.settings then K.settings:RefreshActivePage();K.settings:Reflow() end end
  for i=1,5 do
    local row=CreateFrame("Frame",nil,host);row:SetSize(host:GetWidth(),192);row.index=i;host.rows[i]=row
    row.khqolSection="파티 굴림 규칙";row.settingsRoute={module="convenienceParty",section="파티 굴림 규칙",scope="캐릭터별"}
    row.title=UI:CreateLabel(row,"프리셋 "..i,0,-2)
    row.radios={}
    for j,channel in ipairs({"PARTY","RAID","GUILD"}) do
      local c=channel
      local radio=CreateFrame("CheckButton",nil,row,"UIRadioButtonTemplate");row.radios[c]=radio
      radio:SetSize(20,20);radio:SetPoint("TOPLEFT",100+(j-1)*100,0)
      radio.label=radio:CreateFontString(nil,"OVERLAY","GameFontHighlight");radio.label:SetPoint("LEFT",radio,"RIGHT",3,0);radio.label:SetText(c=="PARTY" and "파티" or c=="RAID" and "공격대" or "길드")
      radio:SetScript("OnClick",function() if valid(row) then draft(row).channel=c;row:Refresh() end end)
      UI.SettingsNavigation:Attach(row,radio,"프리셋 "..i.." "..(c=="PARTY" and "파티 채널" or c=="RAID" and "공격대 채널" or "길드 채널"),function() return draft(row).channel==c end)
    end
    row.name=UI:CreateEditBox(row,0,-34,94,function() return draft(row).name end,nil)
    row.name:SetMaxLetters(0);row.name:SetHeight(28)
    attachCaret(row.name,panel)
    local bodyFrame=CreateFrame("Frame",nil,row,"BackdropTemplate");UI:Surface(bodyFrame);row.bodyFrame=bodyFrame
    row.scroll=CreateFrame("ScrollFrame",nil,bodyFrame,"UIPanelScrollFrameTemplate")
    row.scroll:SetPoint("TOPLEFT",6,-6);row.scroll:SetPoint("BOTTOMRIGHT",-24,6)
    row.body=CreateFrame("EditBox",nil,row.scroll);row.body:SetMultiLine(true);row.body:SetAutoFocus(false)
    row.body:SetFont(UI:Font(),13,"");row.body:SetTextInsets(2,2,2,2);row.body:SetMaxLetters(0)
    if row.body.SetMaxBytes then row.body:SetMaxBytes(4096) end
    row.body:SetJustifyH("LEFT");row.body:SetJustifyV("TOP");row.scroll:SetScrollChild(row.body)
    row.measure=row.scroll:CreateFontString(nil,"OVERLAY");row.measure:SetFont(UI:Font(),13,"");row.measure:Hide()
    local function sizeBody()
      local w=math.max(80,row.scroll:GetWidth());row.body:SetWidth(w);row.measure:SetWidth(w-4)
      row.measure:SetText(row.body:GetText() or "");row.body:SetHeight(math.max(120,row.measure:GetStringHeight()+12))
    end
    row.body:SetScript("OnTextChanged",function()
      sizeBody();if not row.writing and valid(row) then draft(row).body=row.body:GetText() end
      row.count:SetText(P:CharacterCount(row.body:GetText() or "").." / 250자")
    end)
    row.name:HookScript("OnTextChanged",function() if not row.writing and valid(row) then draft(row).name=row.name:GetText() end end)
    row.body:SetScript("OnEscapePressed",function() row.body:ClearFocus();host.drafts[row.entryID or "new-"..row.index]=nil;row:Refresh() end)
    attachCaret(row.body,panel,row.scroll)
    row.count=UI:CreateDescription(row,"",102,-170)
    local title=i==1 and "프리셋 이름 (24글자)" or "프리셋 "..i.." 이름"
    UI.SettingsNavigation:Attach(row,row.name,title,function() return draft(row).name end)
    UI.SettingsNavigation:Attach(row,row.body,i==1 and "파티 안내 문구 (255바이트)" or "프리셋 "..i.." 본문",function() return draft(row).body end)
    row.save=UI:CreateButton(row,i==1 and "프리셋 저장" or "프리셋 "..i.." 저장",0,0,94,function()
      if not valid(row) then return end
      local d=draft(row);local id,error_=P:Save(row.entryID,row.name:GetText(),row.body:GetText(),d.channel)
      if not id then A:Message(error_);return end
      host.drafts[id]=nil;host.drafts["new-"..row.index]=nil;host.newDraft=nil;render()
    end);row.save:SetText("저장")
    row.delete=UI:CreateButton(row,i==1 and "프리셋 삭제" or "프리셋 "..i.." 삭제",0,0,94,function()
      if valid(row) and row.entryID then P:Delete(row.entryID);host.drafts[row.entryID]=nil;render() end
    end,function() return row.entryID~=nil end);row.delete:SetText("삭제")
    row.send=UI:CreateButton(row,i==1 and "굴림 규칙 출력" or "프리셋 "..i.." 메세지 전송",0,0,110,function()
      if valid(row) and row.entryID then P:Output(row.entryID) end
    end,function() return row.entryID~=nil end);row.send:SetText("메세지 전송");row.send.navigationOnly=true
    row.Refresh=function()
      local d=draft(row);row.writing=true
      if not row.name:HasFocus() then row.name:SetText(d.name) end
      if not row.body:HasFocus() then row.body:SetText(d.body) end
      row.writing=nil
      row.radios.PARTY:SetChecked(d.channel=="PARTY");row.radios.RAID:SetChecked(d.channel=="RAID")
      row.radios.GUILD:SetChecked(d.channel=="GUILD")
      row.delete:SetEnabled(row.entryID~=nil);row.send:SetEnabled(row.entryID~=nil);sizeBody()
    end
    row.separator=row:CreateTexture(nil,"ARTWORK");row.separator:SetColorTexture(.35,.58,.55,.8);row.separator:SetHeight(1)
    row.separator:SetPoint("BOTTOMLEFT",0,-6);row.separator:SetPoint("BOTTOMRIGHT",0,-6)
    row.layout=function(w)
      local narrow=w<500;local bw=math.max(100,w-212)
      row:SetWidth(w);row:SetHeight(narrow and 230 or 192)
      bodyFrame:ClearAllPoints();bodyFrame:SetPoint("TOPLEFT",102,-34);bodyFrame:SetSize(narrow and math.max(100,w-102) or bw,128)
      for j,c in ipairs({row.save,row.delete,row.send}) do c:ClearAllPoints();c:SetPoint("TOPLEFT",narrow and (j-1)*112 or w-104,narrow and -190 or -34-(j-1)*38) end
      row:Refresh()
    end
  end
  host.add=UI:CreateButton(host,"새 프리셋",0,0,110,function()
    scope();local data=P:Data();if #(data and data.entries or {})>=5 then return end
    host.newDraft=true;render()
  end,function() local data=P:Data();return #(data and data.entries or {})<5 and not host.newDraft end)
  host.add:SetText("추가 +");host.add.navigationOnly=true
  host.empty=UI:CreateDescription(host,"저장된 프리셋이 없습니다. [추가 +]로 생성하세요.",12,-12)
  host.notice=UI:CreateDescription(host,"",0,0)
  local function layout()
    scope();local data=P:Data();local entries=data and data.entries or {};local empty=#entries==0 and not host.newDraft;local y=empty and -42 or -12
    host.empty:SetShown(empty);host.empty:SetWidth(math.max(100,host:GetWidth()-24))
    for i,row in ipairs(host.rows) do
      local e=entries[i];local visible=e~=nil or host.newDraft and i==#entries+1
      if row.entryID~=(e and e.id or nil) then row.name:ClearFocus();row.body:ClearFocus() end
      row.entryID=e and e.id or nil;row.owner=host.owner;row.generation=host.generation;row:SetShown(visible==true)
      if visible then row:ClearAllPoints();row:SetPoint("TOPLEFT",12,y);row.layout(math.max(100,host:GetWidth()-24));y=y-row:GetHeight()-12 end
    end
    host.add:ClearAllPoints();host.add:SetPoint("TOPLEFT",12,y);host.add:SetShown(#entries<5);host.add:Refresh()
    if #entries<5 then y=y-38 end
    host.notice:ClearAllPoints();host.notice:SetPoint("TOPLEFT",12,y);host.notice:SetWidth(math.max(100,host:GetWidth()-24))
    host.notice:SetText(#entries>5 and "기존 5개 초과 프리셋은 삭제하지 않고 보존합니다. 앞의 5개를 표시하며 새 저장은 최대 5개로 제한합니다." or "")
    host:SetHeight(math.max(1,-y+host.notice:GetStringHeight()+12));return host:GetHeight()
  end
  host.Refresh=layout
  b:Block(host,layout)
  panel.RevealPreset=function(_,id)
    local entry,index=P:Find(id);if not entry then host.newDraft=#(P:Data() and P:Data().entries or {})<5 end
    render()
    local row=entry and host.rows[index] or host.rows[math.min(5,#(P:Data() and P:Data().entries or {})+1)]
    if row and row.name.settingsItemID then UI.SettingsNavigation:Open({module="convenienceParty",section="파티 굴림 규칙"},row.name.settingsItemID) end
  end
  panel:HookScript("OnShow",function() P:RefreshBar() end)
  panel:HookScript("OnHide",function() host.drafts={};host.newDraft=nil;P:FinishBarDrag();P:RefreshBar() end)
  return function(width) panel:SetWidth(width);host:SetWidth(width);b:Reflow();return panel:GetHeight() end,#b.cells
end
