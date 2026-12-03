local _, KHQOL = ...
KHQOL = assert(_G.KHQOL, "Install and enable the KHQOL core addon.")
local Lab=KHQOL.UI.SettingsGroups.labs
KHQOL.LabSettings=Lab
local function proc(content,y)
  if not KHQOL.LabLock:IsUnlocked() then return KHQOL.LabLock:BuildLockedSettings(content,y) end
  local P,UI,T=KHQOL.modules.procAlert,KHQOL.UI,KHQOL.UI.Theme
  P:GetDB(); P.settingsContent=content; content.moduleKey="procAlert"
  local class=select(2,UnitClass("player")) or "WARRIOR"
  local b=UI:CreateBuilder(content,y)
  local function enabled() return P:IsEnabled() end
  b:Section("발동 알림")
  b:Description("버프 상태·시간을 확인할 수 없으면 표시를 생략합니다. 다음 버프/전투 이벤트에서 다시 확인합니다.",true)
  b:Description("등록한 버프가 전투 중 활성화되면 곡선형 HUD로 표시합니다.",true)
  b:Section("등록된 버프")
  b:Description("계정 공용 직업별 발동 버프 목록 · 저장/취소는 편집 초안에 적용합니다. HUD 모양은 현재 전체 프로필에 저장합니다.",true)
  local options={}
  for _,token in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID","DEATHKNIGHT","MONK","DEMONHUNTER","EVOKER"}) do
    if LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token] then
      options[#options+1]={value=token,text=LOCALIZED_CLASS_NAMES_MALE[token]}
    end
  end
  if #options==0 then options={{value=class,text=class}} end
  local list=CreateFrame("Frame",nil,content); list:SetWidth(content:GetWidth());list.settingsNoIndex=true;list.uiControls={}
  local editor=CreateFrame("Frame",nil,content); editor:SetWidth(T.ContentWidth); editor.settingsRoute={module="procAlert",scope="계정 공용 등록 목록"};editor:Hide()
  local lower=CreateFrame("Frame",nil,content); lower:SetWidth(T.ContentWidth)
  local rows,draft,original,editingClass={},nil,nil,nil
  local draftGeneration
  local refreshList,reflow
  local function closeEditor()
    UI:CloseColorPicker()
    draft=nil; original=nil; editingClass=nil; editor:Hide()
    reflow()
  end
  b:Dropdown("클래스",options,function() return class end,function(v) class=v; closeEditor(); refreshList() end)
  local function openEditor(id)
    UI:CloseColorPicker()
    draftGeneration=KHQOL.profileGeneration;original=id; editingClass=class
    draft=id and KHQOL.CopyProfileValue(P:GetBuffs(class)[id]) or {
      spellID="",name="",enabled=true,side="LEFT",slot=1,color={r=.1,g=.6,b=1,a=1},priority="NORMAL",showIcon=true,showName=false,showTime=true}
    editor:Show(); UI:Refresh(editor); reflow()
  end
  b:Button("+ 버프 추가",function() openEditor() end,nil,enabled); b:Flush()
  local listY=b.y
  local listBody=CreateFrame("Frame",nil,content);list:SetParent(listBody);editor:SetParent(listBody)
  content.recordListBody=listBody

  local e=UI:CreateBuilder(editor,0)
  local function editing() return draft~=nil and draftGeneration==KHQOL.profileGeneration and enabled() end
  local function field(key) return draft and draft[key] end
  local function set(key,v) if draft then draft[key]=v end end
  e:Section("버프 정보")
  local idInput=e:Edit("Spell ID",function() return field("spellID") end,function(v) set("spellID",v) end,editing)
  idInput:SetMaxLetters(10)
  local nameInput=e:Edit("버프 이름",function() return field("name") end,function(v) set("name",v) end,editing)
  nameInput:SetMaxLetters(100)
  idInput:HookScript("OnTextChanged",function(box,userInput) if userInput then set("spellID",box:GetText()) end end)
  nameInput:HookScript("OnTextChanged",function(box,userInput) if userInput then set("name",box:GetText()) end end)
  local message
  local function lookup()
    if not draft then return end
    draft.spellID=idInput:GetText(); draft.name=nameInput:GetText()
    local id=tonumber(draft.spellID)
    local name,icon
    if id and id>0 and id==math.floor(id) then name,icon=P:GetSpellDetails(id) end
    if name then draft.name=name; draft.icon=icon; message:SetText("주문 이름과 아이콘을 조회했습니다.")
    else message:SetText("주문 조회 실패: 기존 입력을 유지합니다. ID와 이름을 확인하세요.") end
    UI:Refresh(editor)
  end
  e:Button("이름 / 아이콘 조회",lookup,nil,editing)
  e:Flush()
  local _,lookupY=e:Cell("lookupStatus",1,66)
  local icon=editor:CreateTexture(nil,"ARTWORK"); icon:SetSize(30,30); icon:SetPoint("TOPLEFT",0,lookupY)
  e:Track(icon,0,lookupY)
  message=UI:CreateDescription(editor,"Spell ID 입력 후 조회하세요. 자동 조회 실패 시 이름을 직접 입력할 수 있습니다.",42,lookupY)
  message:SetWidth(T.ContentWidth-42);e:Flush()
  editor.uiControls=editor.uiControls or {}
  editor.uiControls[#editor.uiControls+1]={Refresh=function() icon:SetTexture(draft and draft.icon or "Interface\\Icons\\INV_Misc_QuestionMark") end}
  e:Checkbox("사용",function() return field("enabled") end,function(v) set("enabled",v) end,editing)
  e:Dropdown("HUD 위치",{{value="LEFT",text="왼쪽"},{value="RIGHT",text="오른쪽"}},function() return field("side") end,function(v) set("side",v) end,editing)
  e:Dropdown("우선순위",{{value="HIGH",text="높음"},{value="NORMAL",text="보통"},{value="LOW",text="낮음"}},function() return field("priority") end,function(v) set("priority",v) end,editing)
  e:Color("HUD 색상",function()
    local c=draft and draft.color or {r=1,g=1,b=1,a=1}; return c.r,c.g,c.b,c.a
  end,function(r,g,b,a) if draft then draft.color={r=r,g=g,b=b,a=a} end end,editing,nil,true)
  e:Section("표시")
  for _,item in ipairs({{"showIcon","아이콘"},{"showName","버프 이름"},{"showTime","남은 시간"}}) do
    local key,title=item[1],item[2]
    e:Checkbox(title,function() return field(key) end,function(v) set(key,v) end,editing)
  end
  local function save()
    if not editing() then closeEditor();return end
    local id=tonumber(idInput:GetText()); local name=nameInput:GetText()
    if not id or id<=0 or id~=math.floor(id) or id>2147483647 then message:SetText("유효한 양의 정수 Spell ID를 입력하세요."); return end
    local buffs=P:GetBuffs(editingClass)
    if buffs[id] and id~=original then message:SetText("이 클래스에 이미 등록된 Spell ID입니다."); return end
    local resolved,texture=P:GetSpellDetails(id)
    if resolved then name=resolved end
    if name=="" then message:SetText("주문 조회 실패: 버프 이름을 입력하세요."); return end
    local record=KHQOL.CopyProfileValue(draft)
    record.name=name; record.icon=texture or (tonumber(record.spellID)==id and record.icon or nil)
    P:Normalize(record,id)
    if original and original~=id then buffs[original]=nil end
    buffs[id]=record; closeEditor(); P:Changed(); refreshList()
  end
  e:Button("저장",save,nil,editing); e:Button("취소",closeEditor)
  e:Flush(); editor:SetHeight(-e.y+T.SectionGap)
  idInput:SetScript("OnEnterPressed",function() lookup(); idInput:ClearFocus() end)
  idInput:HookScript("OnEditFocusLost",lookup)
  local l=UI:CreateBuilder(lower,0)
  l:Section("위치")
  l:PositionLock("위치 잠금",function() return not P.unlocked end,function(v) P:SetUnlocked(not v) end,enabled)
  local function slider(title,key,lo,hi,step)
    l:Slider(title,lo,hi,step,function() return P:GetDB().hud[key] end,function(v) P:GetDB().hud[key]=v; P:Changed() end,
      function(v)
        if key=="scale" or key=="alpha" then return string.format("%.0f%%",v*100) end
        return tostring(v).." px"
      end,enabled)
  end
  slider("X 위치","x",-1500,1500,1);slider("Y 위치","y",-1000,1000,1)
  l:Button("위치·간격 기본값 복원",function() local h=P:GetDB().hud;h.x=0;h.y=-180;h.spacing=280;P:Changed() end,nil,enabled)
  l:Section("HUD 모양")
  slider("전체 배율","scale",.5,2,.05);slider("곡선 높이","size",100,600,5)
  slider("좌우 간격","spacing",80,800,5);slider("투명도","alpha",.1,1,.05)
  l:Section("표시")
  l:Checkbox("HUD 애니메이션",function() return P:GetDB().animation end,function(v) P:GetDB().animation=v; P:Changed() end,enabled)
  l:Description("아이콘·이름·남은 시간 및 색상은 버프별 편집에서 설정합니다. 시간 정보가 없으면 활성 상태만 표시합니다.")
  l:Section("충돌 / 우선순위")
  l:Description("각 방향에 하나를 표시합니다. 높은 우선순위 → 먼저 활성화 → 낮은 Spell ID 순으로 선택합니다. 표시 중인 버프가 끝나면 다음 활성 버프로 전환합니다.")
  l:Section("테스트")
  l:Button("HUD 테스트 (8초)",function() P:Test() end,nil,enabled)
  l:Button("테스트 종료",function() P.testUntil=nil; P:Render() end,nil,enabled)
  l:Section("기본값 복원")
  l:Description("현재 프로필의 HUD 설정과 애니메이션을 복원합니다. 클래스별 등록 버프는 유지합니다.")
  lower:SetHeight(-l.y)
  b:Block(listBody,function()
    list:SetWidth(content:GetWidth());editor:SetWidth(content:GetWidth())
    list:ClearAllPoints();list:SetPoint("TOPLEFT",0,0)
    editor:ClearAllPoints();editor:SetPoint("TOPLEFT",0,-list:GetHeight()-T.SectionGap)
    return list:GetHeight()+T.SectionGap+(editor:IsShown() and editor:GetHeight() or 0)
  end)
  b:EndSection();b:Block(lower)
  reflow=function()
    if content.listReflowing then return end;content.listReflowing=true
    if editor.uiBuilder then editor.uiBuilder:Reflow() end
    b:Reflow();content:SetHeight(-(b.reflowBottom or b.y)+T.ContentPadding)
    content.listReflowing=nil
  end
  content.Reflow=function() refreshList() end
  refreshList=function()
    local records={}
    for id,record in pairs(P:GetBuffs(class)) do if P:Normalize(record,id) then records[#records+1]=record end end
    table.sort(records,function(a,b) return a.spellID<b.spellID end)
    local listHeight=0
    for i,record in ipairs(records) do
      local row=rows[i]
      if not row then
        row=CreateFrame("Frame",nil,list); rows[i]=row; row.record=record; row:SetWidth(T.ContentWidth); row:SetHeight(82)
        row.icon=row:CreateTexture(nil,"ARTWORK"); row.icon:SetSize(28,28); row.icon:SetPoint("TOPLEFT",0,-6)
        row.check=UI:CreateCheckbox(row,"",40,-6,function() return row.record.enabled end,function(on) row.record.enabled=on; P:Changed() end,enabled)
        row.check.text:SetWidth(270)
        row.info=UI:CreateDescription(row,"",40,-36); row.info:SetWidth(T.ContentWidth-150)
        row.swatch=row:CreateTexture(nil,"ARTWORK"); row.swatch:SetSize(14,14); row.swatch:SetPoint("TOPRIGHT",-120,-12)
        row.edit=UI:CreateButton(row,"편집",T.ContentWidth-102,-6,48,function() openEditor(row.record.spellID) end,enabled)
        row.delete=UI:CreateButton(row,"삭제",T.ContentWidth-50,-6,48,function()
          local selectedClass=class;local records=P:GetBuffs(class);local record=row.record;local id=record.spellID
          UI:ConfirmRecordDeletion("발동 버프 ‘"..record.name.."’ ("..id..") · "..selectedClass,function()
            if class==selectedClass and P:GetBuffs(selectedClass)==records then return records[id] end
          end,function() records[id]=nil;closeEditor();P:Changed();refreshList();UI:Changed(content) end,
            function() return UI:IsAvailable(row.delete,enabled) end)
        end,enabled)
      end
      row:SetWidth(content:GetWidth());row.check.text:SetWidth(math.max(80,content:GetWidth()-160));row.info:SetWidth(math.max(80,content:GetWidth()-150))
      row.edit:ClearAllPoints();row.edit:SetPoint("TOPRIGHT",-54,-4);row.delete:ClearAllPoints();row.delete:SetPoint("TOPRIGHT",-2,-4)
      row.record=record; row:ClearAllPoints(); row:SetPoint("TOPLEFT",0,-listHeight)
      row.icon:SetTexture(record.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.check.text:SetText(record.name)
      local labels={HIGH="높음",NORMAL="보통",LOW="낮음"}
      row.info:SetText("Spell ID: "..record.spellID.."\n"..(record.side=="LEFT" and "왼쪽" or "오른쪽").." HUD · 우선순위 "..labels[record.priority])
      row.check.text:SetWordWrap(true);row.check.text:SetWidth(math.max(80,content:GetWidth()-200))
      local infoY=-math.max(36,row.check.text:GetStringHeight()+18)
      row.info:ClearAllPoints();row.info:SetPoint("TOPLEFT",40,infoY)
      row.swatch:ClearAllPoints();row.swatch:SetPoint("TOPRIGHT",-120,-12)
      row:SetHeight(math.max(78,-infoY+row.info:GetStringHeight()+T.RowGap));listHeight=listHeight+row:GetHeight()
      row.delete.navigationOnly=true
      local c=record.color; row.swatch:SetColorTexture(c.r,c.g,c.b,1); row:Show(); UI:Refresh(row)
    end
    for i=#records+1,#rows do rows[i]:Hide() end
    if not list.empty then list.empty=UI:CreateDescription(list,"등록된 버프가 없습니다. Spell ID로 버프를 추가하세요.",0,-6) end
    list.empty:SetWidth(content:GetWidth());list.empty:SetShown(#records==0); list:SetHeight(math.max(list.empty:GetStringHeight()+T.RowGap,listHeight)); reflow()
  end
  list.uiControls[1]={Refresh=refreshList}
  UI:RegisterDraft(content,closeEditor)
  content:HookScript("OnHide",function() if not (KHQOL.PositionEditor and KHQOL.PositionEditor.active) then P.testUntil=nil; P:Render() end; closeEditor() end)
  refreshList()
  return -content:GetHeight()
end
Lab:RegisterTab("proc",nil,proc)

KHQOL.ConvenienceSettings:RegisterTab("highlight",nil,function(content,y)
  local H,UI=KHQOL.modules.objectHighlight,KHQOL.UI
  content.moduleKey="objectHighlight"
  H:GetDB();H.statusContent=content
  local b=UI:CreateBuilder(content,y)
  local function enabled() return KHQOL:CanRunModule("objectHighlight") end
  local function changed() H:Sync() end
  b:Section("채집 오브젝트 강조")
  b:Description("보호된 거리·각도 설정은 오브젝트 감지 범위를 제한할 수 있습니다.",true)
  local gather=b:Checkbox("채집 오브젝트 강조 사용",function() return H:GetDB().gatherEnabled end,function(v) H:GetDB().gatherEnabled=v;changed() end,enabled)
  gather.text:SetText("채집 오브젝트 강조")
  for _,c in ipairs(gather.uiCaptions or {}) do if c.region==gather.text then c.text="채집 오브젝트 강조" end end
  UI:AttachTooltip(gather,"채집 오브젝트 강조 사용","게임이 Soft Target으로 선택한 오브젝트 한 개를 강조합니다. 이름표가 없거나 분류가 불확실한 대상은 표시하지 않습니다. 사용 시 Soft Target 설정이 변경됩니다.")
  local function gathering() return enabled() and H:GetDB().gatherEnabled end
  content.gatherRows={}
  for _,entry in ipairs({{"herb","약초","약초"},{"ore","채광","채광"},{"chest","보물상자","물체"}}) do
    local key,title,caption=entry[1],entry[2],entry[3]
    local function db() return H:GetDB().categories[key] end
    local function categoryEnabled() return gathering() and db().enabled end
    local function markerEnabled() return categoryEnabled() and db().displayMode~="SPARKLE" end
    local row=CreateFrame("Frame",nil,content)
    row.settingsNoIndex=true
    row.khqolSection="채집 오브젝트 강조"
    local N=UI.SettingsNavigation
    local getUse=function() return db().enabled end
    local setUse=function(v) db().enabled=v;changed() end
    local use=UI:CreateCheckbox(row,caption.." 강조",0,0,getUse,setUse,gathering)
    -- Preserve existing routes and usage IDs while changing only visible captions/layout.
    N:Attach(content,use,title.." 강조 사용",getUse,setUse,gathering)
    local getEffect=function() return db().effect end
    local setEffect=function(v) db().effect=v;changed() end
    local effect=UI:CreateDropdown(row,150,0,240,KHQOL.ObjectHighlightEffects.options,getEffect,setEffect,markerEnabled)
    N:Attach(content,effect,title.." 강조",getEffect,setEffect,markerEnabled)
    local getColor=function() return unpack(db().color) end
    local setColor=function(r,g,b) db().color={r,g,b};changed() end
    local color=UI:CreateColorPicker(row,"",0,24,getColor,setColor,markerEnabled)
    N:Attach(content,color,title.." 색상",getColor,setColor,markerEnabled)
    local label=UI:CreateDescription(row,"색상",0,0);label:SetWidth(34)
    row.use,row.effect,row.color,row.colorLabel=use,effect,color,label
    content.gatherRows[key]=row
    b:Block(row,function()
      local width=row:GetWidth()
      use.text:SetWidth(112)
      local narrow=width<500
      local x,y=narrow and 0 or 150,narrow and -36 or 0
      local colorX=math.max(x+120,width-96)
      effect:ClearAllPoints();effect:SetPoint("TOPLEFT",row,"TOPLEFT",x,y)
      effect:FitDropdownWidth(math.max(80,colorX-x-48))
      label:ClearAllPoints();label:SetPoint("TOPLEFT",row,"TOPLEFT",colorX-38,y-5)
      color:ClearAllPoints();color:SetPoint("TOPLEFT",row,"TOPLEFT",colorX,y);color:SetWidth(90)
      return (narrow and 36 or 0)+math.max(36,effect:GetHeight(),color:GetHeight())+UI.Theme.RowGap
    end)
    b:Dropdown(title.." 표시 방식",{{value="MARKER",text="기존 강조만"},{value="SPARKLE",text="금빛 반짝임만"},{value="BOTH",text="기존 강조 + 금빛 반짝임"}},
      function() return db().displayMode end,function(v) db().displayMode=v;changed() end,categoryEnabled)
  end
  b:Section("기존 강조 설정")
  b:Slider("강조 크기",40,240,5,function() return H:GetDB().size end,function(v) H:GetDB().size=v;changed() end,function(v) return v.." px" end,gathering)
  b:Slider("강조 투명도",.1,1,.05,function() return H:GetDB().alpha end,function(v) H:GetDB().alpha=v;changed() end,function(v) return string.format("%.0f%%",v*100) end,gathering)
  b:Slider("강조 X 위치",-200,200,1,function() return H:GetDB().offsetX end,function(v) H:GetDB().offsetX=v;changed() end,function(v) return v.." px" end,gathering)
  b:Slider("강조 Y 위치",-200,100,1,function() return H:GetDB().offsetY end,function(v) H:GetDB().offsetY=v;changed() end,function(v) return v.." px" end,gathering)
  b:Description("X가 커지면 오른쪽, Y가 작아지면 아래로 이동합니다. 기본 위치는 X 0 / Y -60px입니다. 이미지에는 종류별 색상과 공통 크기 설정을 적용하며, 위치 조절은 감지 거리를 바꾸지 않습니다.")
  b:Button("강조 위치 초기화",function() local d=H:GetDB();d.offsetX=0;d.offsetY=-60;changed() end,nil,gathering)
  b:Checkbox("강조 이미지 점멸",function() return H:GetDB().blink end,function(v) H:GetDB().blink=v;changed() end,gathering)
  b:Slider("반짝임 주기",.5,2,.5,function() return H:GetDB().blinkPeriod end,function(v) H:GetDB().blinkPeriod=v;changed() end,
    function(v) return string.format("%.1f초",v) end,function() return gathering() and H:GetDB().blink end,
    "어두워졌다가 다시 밝아지는 한 번의 주기입니다. 강조 투명도를 기준으로 점멸합니다.")
  b:Checkbox("전투 중 강조 표시",function() return H:GetDB().showInCombat end,function(v) H:GetDB().showInCombat=v;changed() end,gathering)
  b:Section("금빛 반짝임 설정")
  b:Description("종류별 표시 방식에서 금빛 반짝임만 또는 함께 표시를 선택하세요. 기존 이미지 점멸과 독립적으로 재생하며, 전문기술·전투 표시 조건은 기존 강조와 같습니다.",true)
  b:Slider("반짝임 크기",.5,3,.1,function() return H:GetDB().sparkleScale end,function(v) H:GetDB().sparkleScale=v;changed() end,function(v) return string.format("%.0f%%",v*100) end,gathering)
  b:Slider("반짝임 투명도",.1,1,.05,function() return H:GetDB().sparkleAlpha end,function(v) H:GetDB().sparkleAlpha=v;changed() end,function(v) return string.format("%.0f%%",v*100) end,gathering)
  b:Color("반짝임 색상",function() return unpack(H:GetDB().sparkleColor) end,function(r,g,bv) H:GetDB().sparkleColor={r,g,bv};changed() end,gathering)
  b:Slider("반짝임 X 위치",-200,200,1,function() return H:GetDB().sparkleOffsetX end,function(v) H:GetDB().sparkleOffsetX=v;changed() end,function(v) return v.." px" end,gathering)
  b:Slider("반짝임 Y 위치",-240,100,1,function() return H:GetDB().sparkleOffsetY end,function(v) H:GetDB().sparkleOffsetY=v;changed() end,function(v) return v.." px" end,gathering)
  b:Button("반짝임 위치 초기화",function() local d=H:GetDB();d.sparkleOffsetX=0;d.sparkleOffsetY=-100;changed() end,nil,gathering)
  b:Description("기본 흰색은 소재 원래의 금빛을 유지합니다. 크기·위치는 이름표 기준의 초기값으로 카메라/배율에 맞춰 조정하세요. 2D 표시이므로 지형 뒤 가림이나 3D 부착을 보장하지 않습니다.")
  b:Section("주의사항")
  b:Description("효과 해제에는 게임 재시작이 필요할 수 있습니다. /reload만으로 완료되지 않을 수 있습니다.",true)
  b:Description("Forever Loot Sparkles와 중복 사용할 수 없습니다. 해당 애드온이 로드되어 있으면 적용·복원을 보류하고 복원 기록을 유지합니다.")
  b:Description("Lueur가 로드되면 새 채집 강조의 적용·복원을 보류합니다. 다른 곳에서 Soft Target 값을 바꾸면 강조를 중지하고 그 변경을 보존합니다. 충돌을 해결한 뒤 사용 토글로 다시 적용하세요.")
  b:Section("현재 적용 상태")
  b:Button("오브젝트 진단 출력",function() H.gathering:PrintDiagnostics() end)
  b:Description("표시되지 않는 오브젝트 가까이에서 바라본 뒤 진단을 실행하세요. 설정·감지·분류·이름표·효과 오류를 대화창에 출력합니다. /오브젝트진단 명령도 사용할 수 있습니다.")
  local statusY=b.y
  H.statusText=UI:CreateDescription(content,H:GetStatus(),0,statusY)
  H.statusText:SetWidth(UI.Theme.ContentWidth)
  b:Block(H.statusText,function() return math.max(18,H.statusText:GetStringHeight()+UI.Theme.RowGap) end)
  local softStatus=UI:CreateDescription(content,H.gathering:GetStatus(),0,b.y)
  softStatus:SetWidth(UI.Theme.ContentWidth)
  b:Block(softStatus,function() return math.max(18,softStatus:GetStringHeight()+UI.Theme.RowGap) end)
  function H:RefreshStatus()
    if not content:IsShown() then return end
    H.statusText:SetHeight(0);H.statusText:SetText(H:GetStatus())
    softStatus:SetHeight(0);softStatus:SetText(H.gathering:GetStatus())
    b:Reflow();content:SetHeight(-(b.reflowBottom or b.y)+UI.Theme.ContentPadding)
  end
  content.Reflow=function() H:RefreshStatus() end
  content.uiControls[#content.uiControls+1]={Refresh=function() H:RefreshStatus() end}
  content.uiControls[#content.uiControls]:Refresh()
  return -content:GetHeight()
end)

