local KHQOL = _G.KHQOL
local UI,T=KHQOL.UI,KHQOL.UI.Theme
-- Stable cells keep subordinate controls in place when switches change.
-- Availability changes, never row visibility, so neighboring labels cannot shift.
function KHQOL.modules.generalConvenience:BuildSettings(parent,y,panelKey)
  local M=self; local G=KHQOL.modules.general
  local function get(k) return function() return M:GetDB()[k] end end
  local function set(k) return function(v) M:GetDB()[k]=v; M:ApplySettings() end end
  local function legacy(k) return function() return G:GetDB()[k] end end
  local function legacySet(k) return function(v) G:SetConvenienceEnabled(k,v) end end
  local function supportedItems() return C_TooltipInfo and type(C_TooltipInfo.GetItemByID)=="function" and type(ITEM_SPELL_KNOWN)=="string" end
  local function check(title,getter,setter,tip,enabled,children)
    return {title=title,get=getter,set=setter,tip=tip,enabled=enabled,children=children or {}}
  end
  local party,guild=legacy("declinePartyInvites"),legacy("declineGuildInvites")
  local A=KHQOL.modules.chatAutomation
  local prefixes=check("말머리 사용",legacy("chatPrefixes"),legacySet("chatPrefixes"),"일반·파티·길드·공격대 발신에 적용합니다. 각 10글자, 캐릭터별 저장. /말머리 명령도 사용할 수 있습니다. 전투 중에도 채팅 제한이 없으면 적용하며, 제한·상태 확인 불가·전투 중 보호된 입력창에서는 원문을 유지합니다.",function() return A.preSendSupported==true end)
  prefixes.fields={}
  for _,entry in ipairs({{"SAY","일반 말머리"},{"PARTY","파티 말머리"},{"GUILD","길드 말머리"},{"RAID","공격대 말머리"}}) do
    local channel,title=entry[1],entry[2]
    prefixes.fields[#prefixes.fields+1]={title=title.." (최대 10글자)",get=function() return A:GetPrefix(channel) end,set=function(v) A:SetPrefix(channel,v) end}
  end
  prefixes.button={title="말머리 초기화",click=function() A:ResetPrefixes() end}
  local greeting=check("파티 자동 인사",legacy("chatAutoGreeting"),legacySet("chatAutoGreeting"),"새 파티 구성·참여 후 1.5초 뒤 한 번 전송합니다. 접속·재접속·지역 이동·파티원 변경에는 보내지 않습니다. 기본값은 OFF입니다.",nil,{
    check("공격대 자동 인사",legacy("chatRaidGreeting"),legacySet("chatRaidGreeting"),"공격대 참여 시 RAID 채널로 인사합니다. 기본 OFF.")})
  greeting.fields={{title="인사말 (캐릭터별 저장 · 최대 255바이트)",get=function() return A:GetGreeting() end,set=function(v) A:SetGreeting(v) end}}
  local prefixSections={{title="말머리",items={prefixes}}}
  local partySections={
    {title="파티 버튼",items={}},
    {title="전리품 설정",items={}},
    {title="귓속말 신청 관리",items={}},
    {title="파티 초대",items={
      check("Alt+좌클릭 파티 초대",legacy("chatAltInvite"),legacySet("chatAltInvite"),"채팅 캐릭터 이름을 Alt+좌클릭하여 초대합니다. Forever 이름·성을 지원합니다. /초대진단으로 설정·훅·최근 처리 결과를 확인합니다. /파티요청 전체이름은 전송 전 귓속말 초안을 엽니다."),
    }},
    {title="파티 자동 인사",items={greeting}},
    {title="파티 굴림 규칙",items={}},
  }
  local commonSections={
    {title="기본 설정",items={check("기본 대화창 편의",legacy("chatEnhancement"),legacySet("chatEnhancement"),
      "대화 입력 커서 이동, 이전 대화 호출, 링크 툴팁 및 URL 복사를 개선합니다."),
      check("상인 판매목록 확장",get("merchantExpanded"),set("merchantExpanded"),"기본 순서대로 4열 × 5행으로 확장합니다. 상점 변경 애드온과 충돌하면 적용하지 않습니다.")}},
    {title="아이템",items={
      check("착용 아이템 레벨 표시",get("equipmentLevels"),set("equipmentLevels"),"캐릭터창의 착용 아이템 아이콘 안쪽 위 중앙에 아이템 레벨 숫자만 표시합니다. 빈 칸·탄약은 제외합니다.",function() return M:EquipmentLevelsSupported() end),
      check("퀘스트 보상 최고 판매가 표시",get("questRewardBestPrice"),set("questRewardBestPrice"),"선택 보상 중 상점 판매가에 수량을 곱한 금액이 가장 높은 아이템에 동전을 표시합니다."),
      check("아이템 파괴 자동 입력",legacy("autoConfirmDestroy"),legacySet("autoConfirmDestroy"),"파괴 확인 문구를 자동 입력합니다. 최종 확인은 직접 선택합니다."),
      check("잡템 자동 판매",legacy("autoSellJunk"),legacySet("autoSellJunk"),"상점에서 잡템을 자동 판매합니다. 보호 목록의 아이템이 가방에 있거나 가방을 확인할 수 없으면 슬롯별로 검사합니다."),
      check("자동 수리",legacy("autoRepair"),legacySet("autoRepair"),"상점에서 수리 비용을 지불할 수 있을 때 수리합니다.",nil,{
        check("길드 자금 우선 사용",legacy("useGuildFunds"),function(v) G:GetDB().useGuildFunds=v end,"권한·잔액·한도가 충분하면 길드 자금으로, 부족하면 개인 골드로 수리합니다.")}),
      check("이미 습득한 아이템 표시",get("knownItems"),set("knownItems"),"습득 여부가 확인된 도안·탈것에 체크 표시합니다.",supportedItems,{
        check("도안",get("recipes"),set("recipes")),check("탈것",get("mounts"),set("mounts")),
        check("가방",get("bags"),set("bags")),check("상점",get("merchant"),set("merchant"))})}},
    {title="가방 휴지통",items={}},
    {title="자동 거절",items={
      check("결투 요청",get("declineDuel"),set("declineDuel"),"결투 요청을 자동 거절합니다. 펫 대전·대기열은 제외합니다.",function() return type(CancelDuel)=="function" and type(StaticPopup_FindVisible)=="function" end),
      check("거절 채팅 알림",get("declineReport"),set("declineReport"),"결투 요청·파티 초대·길드 초대의 거절 결과를 공통으로 대화창에 표시합니다."),
      check("길드 초대",guild,legacySet("declineGuildInvites"),"길드 초대를 자동 거절합니다.",function() return type(DeclineGuild)=="function" end),
      check("파티 초대",party,legacySet("declinePartyInvites"),"파티 초대를 자동 거절합니다. 명단을 확인할 수 없으면 초대를 유지합니다. 그룹 찾기·대기열은 제외합니다.",function() return type(DeclineGroup)=="function" and type(StaticPopup_FindVisible)=="function" end,{
        check("친구 허용",get("allowFriends"),set("allowFriends"),"게임 내 캐릭터 친구 목록 기준입니다. Battle.net 친구는 포함하지 않습니다."),
        check("길드원 허용",get("allowGuild"),set("allowGuild"))})}},
    {title="버프 알림",items={}},
  }
  local sections={}
  local function append(section) sections[#sections+1]=section end
  local function selectItems(section,predicate)
    local result={title=section.title,items={}}
    for _,item in ipairs(section.items) do if predicate(item.title) then result.items[#result.items+1]=item end end
    if #result.items>0 then append(result) end
  end
  if panelKey=="chat" then sections=prefixSections
  elseif panelKey=="party" then sections=partySections
  elseif panelKey=="bags" then
    selectItems(commonSections[2],function(title) return title~="잡템 자동 판매" and title~="자동 수리" end)
    append(commonSections[3])
  elseif panelKey=="merchant" then
    selectItems(commonSections[1],function(title) return title=="상인 판매목록 확장" end)
    selectItems(commonSections[2],function(title) return title=="잡템 자동 판매" or title=="자동 수리" end)
  elseif panelKey=="communication" then
    selectItems(commonSections[1],function(title) return title=="기본 대화창 편의" end)
    append(commonSections[5])
  elseif panelKey=="decline" then append(commonSections[4])
  else sections=commonSections end
  local page=CreateFrame("Frame",nil,parent); page:SetPoint("TOPLEFT",0,y); page:SetWidth(parent:GetWidth())
  local step=T.RowHeight+T.RowGap
  local refresh
  for _,section in ipairs(sections) do
    section.frame=CreateFrame("Frame",nil,page); section.frame:SetWidth(page:GetWidth())
    section.group=UI:CreateSettingsAccordion(section.frame,section.title,UI:SettingsAccordionID(parent,section.title),function() refresh();UI:RefreshAccordionLayout(parent) end,nil,true)
    section.group.row:SetPoint("TOPLEFT",0,-T.SectionGap)
    section.body=CreateFrame("Frame",nil,section.frame);section.body.settingsDisclosure=section.group
    section.body:SetWidth(page:GetWidth())
    section.measure={}
    for _,item in ipairs(section.items) do
      local cell=CreateFrame("Frame",nil,section.body); cell:SetWidth(page:GetWidth()); item.cell=cell; item.controls={}
      if section.title=="파티 자동 인사" then cell.khqolSection=section.title end
      section.measure[#section.measure+1]=item
      local c=UI:CreateCheckbox(cell,item.title,0,0,item.get,item.set,item.enabled)
      UI:AttachTooltip(c,item.title,item.tip); item.controls[1]=c
      for index,child in ipairs(item.children) do
        section.measure[#section.measure+1]=child
        local function enabled() return item.get() and (not item.enabled or item.enabled()) end
        local childColumn=item.title=="이미 습득한 아이템 표시" and (index-1)%2 or 0
        local childRow=item.title=="이미 습득한 아이템 표시" and math.floor((index-1)/2)+1 or index
        if section.title=="자동 거절" then childColumn=index;childRow=0 end
        local control=UI:CreateCheckbox(cell,child.title,childColumn*100,-childRow*step,child.get,child.set,enabled)
        control.childColumn,control.childRow=childColumn,childRow
        UI:AttachTooltip(control,child.title,child.tip); item.controls[#item.controls+1]=control
      end
      local function fieldsEnabled() return item.get() and (not item.enabled or item.enabled()) end
      for _,field in ipairs(item.fields or {}) do
        section.measure[#section.measure+1]=field
        field.label=UI:CreateLabel(cell,field.title,T.ContentPadding,0,T.LabelFontSize)
        field.label:SetWordWrap(true)
        field.box=UI:CreateEditBox(cell,T.ContentPadding,0,200,field.get,field.set,fieldsEnabled)
        if UI.SettingsNavigation then UI.SettingsNavigation:Attach(cell,field.box,field.title,field.get,field.set,fieldsEnabled) end
        -- Byte cap is only an input guard. ValidateText enforces Unicode counts
        -- on commit, without OnTextChanged rewriting or interfering with IME.
        field.box:SetMaxLetters(1024)
        UI:AttachTooltip(field.box,field.title,"Enter 또는 포커스 이동으로 저장 · Esc로 취소. 제어 문자·색상·링크 코드는 사용할 수 없습니다.")
      end
      if item.button then
        section.measure[#section.measure+1]=item.button
        item.button.control=UI:CreateButton(cell,item.button.title,T.ContentPadding,0,180,item.button.click,fieldsEnabled)
      end
      cell:SetHeight((item.title=="이미 습득한 아이템 표시" and 3 or #item.controls)*step)
      if section.title=="자동 거절" then cell:SetHeight(step) end
    end
    if section.title=="가방 휴지통" then
      section.extraSettings=CreateFrame("Frame",nil,section.body)
      section.extraSettings.khqolSection=section.title
      section.layoutExtraSettings,section.optionCount=M:BuildBagTrashSettings(section.extraSettings)
      table.insert(section.measure,section.extraSettings)
    elseif section.title=="파티 버튼" then
      local settings=CreateFrame("Frame",nil,section.body)
      settings.khqolSection=section.title
      section.extraSettings=settings
      local p=M.partyControl
      local b=UI:CreateBuilder(settings,0)
      local function enabled() return p:GetDB().enabled end
      b:Checkbox("파티 버튼 표시",enabled,function(value) p:GetDB().enabled=value;p:Configure() end)
      b:Slider("파티 버튼 크기",24,96,1,function() return p:GetDB().size end,
        function(value) p:GetDB().size=value;p:Configure() end,function(value) return value.." px" end,enabled)
      b:Slider("파티 버튼 투명도",0,90,1,function() return 100-p:GetDB().opacity end,
        function(value) p:GetDB().opacity=100-value;p:Configure() end,function(value) return value.."%" end,enabled)
      for _,entry in ipairs({{"greeting","파티 인사 메시지"},{"farewell","파티 작별 인사 메시지"}}) do
        local key,title=unpack(entry)
        local box=b:Edit(title,function() return p:GetMessage(key) end,function(value) p:SetMessage(key,value) end)
        box:SetMaxLetters(1024)
        UI:AttachTooltip(box,title,key=="greeting" and "최대 255바이트. 빈칸이면 인사를 보내지 않습니다."
          or "최대 255바이트. 빈칸이면 우클릭 시 작별 인사 없이 탈퇴를 요청합니다.")
      end
      b:Button("파티 버튼 위치 초기화",function() p:ResetPosition() end)
      b:Flush()
      section.optionCount=#b.cells
      section.layoutExtraSettings=function(width)
        settings:SetWidth(width);b:Reflow();return settings:GetHeight()
      end
      table.insert(section.measure,settings)
    elseif section.title=="전리품 설정" or section.title=="귓속말 신청 관리" then
      local settings=CreateFrame("Frame",nil,section.body);settings.khqolSection=section.title;section.extraSettings=settings
      local b=UI:CreateBuilder(settings,0);M.partyTools:BuildSettings(b,section.title);b:Flush();section.optionCount=#b.cells
      section.layoutExtraSettings=function(width) settings:SetWidth(width);b:Reflow();return settings:GetHeight() end
      table.insert(section.measure,settings)
    elseif section.title=="파티 굴림 규칙" then
      local settings=CreateFrame("Frame",nil,section.body)
      settings.khqolSection=section.title;section.extraSettings=settings
      section.layoutExtraSettings,section.optionCount=A.partyRules:BuildSettings(settings)
      table.insert(section.measure,settings)
    elseif section.title=="버프 알림" then
      local buff=CreateFrame("Frame",nil,section.body)
      buff.khqolSection=section.title
      section.extraSettings=buff
      local b=UI:CreateBuilder(buff,0)
      local function get(key) return function() return M:GetDB().buffThanks[key] end end
      local function set(key) return function(value) M:GetDB().buffThanks[key]=value;M.buffThanks:Configure() end end
      local use=b:Checkbox("버프 알림",get("enabled"),set("enabled"))
      -- Keep the existing navigation/metric identity while clarifying its role.
      use.text:SetText("버프 감사 알림 사용")
      b:Description("버프 수신 동작",true)
      local actionRow=CreateFrame("Frame",nil,buff);actionRow:SetSize(buff:GetWidth(),36);actionRow.radios={}
      for index,option in ipairs({{value="WHISPER",text="아이콘 클릭"},{value="AUTO_EMOTE",text="자동 감사 표현"}}) do
        local value=option.value
        local radio=UI:CreateCheckbox(actionRow,option.text,(index-1)*160,0,function() return M:GetDB().buffThanks.action==value or value=="WHISPER" and M:GetDB().buffThanks.action~="AUTO_EMOTE" end,
          function() M:GetDB().buffThanks.action=value;M.buffThanks:Configure() end,get("enabled"))
        actionRow.radios[index]=radio;radio.text:SetWordWrap(false)
        -- Reuse the common binding/availability/layout with a radio indicator.
        for _,texture in ipairs({radio:GetNormalTexture(),radio:GetDisabledTexture(),radio:GetCheckedTexture(),radio:GetHighlightTexture(),radio.GetDisabledCheckedTexture and radio:GetDisabledCheckedTexture()}) do
          if texture then texture:SetAlpha(0) end
        end
        local refreshRadio=radio.Refresh
        radio.Refresh=function()
          refreshRadio();radio.state:SetText(radio:GetChecked() and "●" or "○")
          radio.state:SetFont(UI:Font(),20,"");radio.state:SetTextColor(unpack(T.TextPrimary))
        end
        radio:Refresh()
      end
      b:Block(actionRow,function()
        local half=actionRow:GetWidth()/2
        for index,radio in ipairs(actionRow.radios) do
          radio:ClearAllPoints();radio:SetPoint("TOPLEFT",actionRow,"TOPLEFT",(index-1)*half,0)
          radio.text:SetWidth(math.max(40,half-T.CheckboxSize-T.CheckboxLabelGap));radio.text:SetWordWrap(false)
        end
        return 36
      end)
      b:Description("자동 감사 표현은 현재 대상을 유지하며 버프 제공자에게 감사 표현을 요청합니다. 자동 모드에서는 아이콘이 표시되지 않습니다.",true)
      local function iconEnabled() local cfg=M:GetDB().buffThanks;return cfg.enabled and cfg.action~="AUTO_EMOTE" end
      for _,caption in ipairs(use.uiCaptions or {}) do if caption.region==use.text then caption.text="버프 감사 알림 사용" end end
      local lock=b:PositionLock("버프 알림 위치 잠금",get("locked"),function(value) M.buffThanks:SetLocked(value) end,iconEnabled,"버프 알림")
      UI:AttachTooltip(lock,"버프 알림 위치 잠금","잠금을 풀고 설정창을 닫은 뒤 비전투 중에 알림 또는 ‘버프 감사 알림 · 이동’ 예시를 드래그하세요. 이동 후 잠그면 위치를 고정합니다.")
      local message=b:Edit("버프 감사 메시지",function() return M.buffThanks:GetMessage() end,
        function(value) M.buffThanks:SetMessage(value) end,iconEnabled)
      message:SetMaxLetters(1024)
      UI:AttachTooltip(message,"버프 감사 메시지","최대 255바이트. 빈칸은 기본 문구를 사용합니다.")
      b:Slider("버프 아이콘 크기",32,112,1,get("size"),set("size"),function(v) return v.." px" end,iconEnabled)
      b:Dropdown("새 알림 표시 방향",{{value="right",text="오른쪽"},{value="left",text="왼쪽"}},
        get("direction"),set("direction"),iconEnabled)
      b:Slider("알림 유지 시간",10,30,1,get("duration"),set("duration"),function(v) return v.."초" end,iconEnabled)
      b:Flush()
      section.optionCount=#b.cells
      section.layoutExtraSettings=function(width)
        buff:SetWidth(width)
        b:Reflow()
        return buff:GetHeight()
      end
      table.insert(section.measure,buff)
    end
  end
  local status=UI:CreateDescription(page,"",0,0)
  refresh=function()
    local top=0; local width=math.min(T.FormMaxWidth,parent:GetWidth());page:SetWidth(width)
    for _,section in ipairs(sections) do
      local f=section.frame;f:ClearAllPoints();f:SetPoint("TOPLEFT",0,top);f:SetWidth(width)
      section.group.row:SetWidth(width);section.group:SetOptionCount(math.max(section.focusFoldable and 2 or 0,section.optionCount or #section.measure))
      local headerHeight=T.SectionGap+section.group.row:GetHeight()+T.RowGap
      section.body:SetPoint("TOPLEFT",0,-headerHeight);section.body:SetWidth(width)
      local expanded=section.group:IsExpanded();section.body:SetShown(expanded)
      local columns=width<T.CheckTwoColumnWidth and 1 or 2
      if panelKey then columns=1 end
      for _,item in ipairs(section.items) do for _,control in ipairs(item.controls) do
        control.text:SetWidth(width)
        if control.text:GetStringWidth()+T.CheckboxSize+T.CheckboxLabelGap+T.ContentPadding>(width-T.ColumnGap)/2 then columns=1 end
      end end
      section.columns=columns
      local cellWidth=(width-(columns-1)*T.ColumnGap)/columns
      local rowTop=0;local rowHeight=0
      for index,item in ipairs(section.items) do
        local column=(index-1)%columns
        if column==0 and index>1 then rowTop=rowTop-rowHeight;rowHeight=0 end
        item.cell:ClearAllPoints();item.cell:SetPoint("TOPLEFT",column*(cellWidth+T.ColumnGap),rowTop);item.cell:SetWidth(cellWidth)
        local childTop=0
        for ci,control in ipairs(item.controls) do
          local indent=ci>1 and T.ContentPadding or 0
          control.text:SetWidth(math.max(40,cellWidth-indent-T.CheckboxSize-T.CheckboxLabelGap));control.text:SetWordWrap(true)
          control:ClearAllPoints();control:SetPoint("TOPLEFT",indent,childTop)
          childTop=childTop-math.max(step,control.text:GetStringHeight()+12)
        end
        for _,field in ipairs(item.fields or {}) do
          field.label:ClearAllPoints();field.label:SetPoint("TOPLEFT",T.ContentPadding,childTop)
          field.label:SetWidth(math.max(1,cellWidth-T.ContentPadding*2))
          childTop=childTop-field.label:GetStringHeight()-T.RowGap
          field.box:ClearAllPoints();field.box:SetPoint("TOPLEFT",T.ContentPadding,childTop)
          field.box:SetWidth(math.max(1,cellWidth-T.ContentPadding*2))
          childTop=childTop-T.EditBoxHeight-T.RowGap*2
        end
        if item.button then
          local button=item.button.control
          button:ClearAllPoints();button:SetPoint("TOPLEFT",T.ContentPadding,childTop)
          button:SetWidth(math.max(1,math.min(180,cellWidth-T.ContentPadding*2)))
          childTop=childTop-T.ButtonHeight-T.RowGap*2
        end
        item.cell:SetHeight(-childTop);rowHeight=math.max(rowHeight,-childTop)
      end
      local bodyHeight=-rowTop+rowHeight
      if section.extraSettings then
        local gap=bodyHeight>0 and T.SectionGap or 0
        section.extraSettings:ClearAllPoints();section.extraSettings:SetPoint("TOPLEFT",0,-bodyHeight-gap)
        bodyHeight=bodyHeight+gap+section.layoutExtraSettings(width)
      end
      section.body:SetHeight(bodyHeight)
      f:SetHeight(headerHeight+(expanded and section.body:GetHeight() or 0));top=top-f:GetHeight()
    end
    local text=(not panelKey or panelKey=="merchant") and (M.merchantPending and "상점 확장: 전투가 끝나면 적용합니다." or (M:GetDB().merchantExpanded and M.merchantUnavailable and "상점 확장 미적용: "..M.merchantUnavailable or "")) or ""
    status:ClearAllPoints();status:SetPoint("TOPLEFT",0,top-6); status:SetWidth(width); status:SetText(text)
    status:SetShown(text~="")
    if text~="" then top=top-math.max(step,status:GetStringHeight()+12) end
    page:SetHeight(-top); parent:SetHeight(-y-top)
  end
  local sentinel=CreateFrame("Frame",nil,page); sentinel.Refresh=refresh; sentinel.layoutRefresh=true
  UI:RegisterControl(page,sentinel); refresh()
  parent.generalSections=sections
  if not panelKey or panelKey=="bags" then M.commonSections=sections end
  return y-page:GetHeight()
end

function KHQOL.modules.generalConvenience:OpenTrashSettings()
  local N=UI.SettingsNavigation
  if not N:Open({module="generalConvenience",section="가방 휴지통"}) then return end
  for _,section in ipairs(self.commonSections or {}) do
    section.focusFoldable=true
    UI.disclosureStates[section.group.id]=section.title=="가방 휴지통"
    section.group:Refresh()
  end
  KHQOL.settings:RefreshActivePage();KHQOL.settings:Reflow()
end
