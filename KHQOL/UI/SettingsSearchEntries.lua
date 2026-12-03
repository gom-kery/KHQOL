-- Search entry points are presentation metadata, never modules or saved settings.
-- Explicit existing control IDs define independent features; no title blacklist.
local _,K=...
local N,R=K.UI.SettingsNavigation,K.UI.SettingsRegistry
local controls={
  {route={module="convenienceParty",screen="party",section="전리품 설정"},title="던전 입장 시 전리품 설정 표시",id="convenienceParty//////전리품 설정/던전 입장 시 전리품 설정 표시",searchAliases="전리품 분배 품질 loot"},
  {route={module="convenienceParty",screen="party",section="귓속말 신청 관리"},title="귓속말 신청 관리",id="convenienceParty//////귓속말 신청 관리/귓속말 신청 관리",searchAliases="귓말 파티모집 신청 거절 직업 필터"},
  {route={module="todo",screen="note"},title="좌표 일괄 등록",id="todo///////좌표 일괄 등록",searchAliases="좌표 붙여넣기 원문 저장"},

  {route={module="buffReminder",screen="buff",section="버프 등록"},title="약초 찾기",id="buffReminder//////버프 등록/약초 찾기"},
  {route={module="buffReminder",screen="buff",section="버프 등록"},title="광물 찾기",id="buffReminder//////버프 등록/광물 찾기"},
  {route={module="basicUI",screen="nativeAlerts",section="세계 새로고침 알림",scope="계정 공용"},title="세계 새로고침 알림",id="basicUI//////세계 새로고침 알림/세계 새로고침 알림",searchAliases="세계 새로고침 Shard Transfer"},
  -- Existing controls are the representatives; IDs remain their original IDs.
  {route={module="basicUI",screen="basic"},title="토템바 크기",id="basicUI///////토템바 크기",searchLabel="토템바",searchAliases="토템 totem"},
  {route={module="basicUI",screen="nativeAlerts",section="주사위 굴림",scope="계정 공용"},title="주사위 굴림 외형 변경",id="basicUI//////주사위 굴림/주사위 굴림 외형 변경",searchLabel="주사위 굴림",searchAliases="전리품 주사위 loot roll"},
  {route={module="basicUI",screen="nativeAlerts",section="알림",scope="계정 공용"},title="기본 알림 위치·크기 변경",id="basicUI//////알림/기본 알림 위치·크기 변경",searchLabel="도안·아이템 획득 알림",searchAliases="아이템 습득 도안 획득 loot recipe"},
  {route={module="buffReminder",screen="buff",section="알림 모양"},title="버프 종료 사전 알림",id="buffReminder//////알림 모양/버프 종료 사전 알림"},
  {route={module="convenienceParty",screen="party",section="파티 굴림 규칙"},title="굴림 규칙 프리셋",id="convenienceParty//////파티 굴림 규칙/굴림 규칙 프리셋"},
  {route={module="range",screen="range",section="대상 거리"},title="고정 구간 표시",id="range//////대상 거리/고정 구간 표시"},
  {route={["module"]="convenienceChat",["screen"]="chat"},title="말머리 사용",id="convenienceChat///////말머리 사용"},
  {route={["module"]="generalConvenience",["screen"]="communication"},title="기본 대화창 편의",id="generalConvenience///////기본 대화창 편의"},
  {route={["module"]="generalConvenience",["screen"]="communication",["section"]="버프 알림"},title="버프 알림",id="generalConvenience//////버프 알림/버프 알림"},
  {route={["module"]="generalConvenience",["screen"]="bags",["section"]="가방 휴지통"},title="가방 휴지통 사용",id="generalConvenience//////가방 휴지통/가방 휴지통 사용"},
  {route={["module"]="generalConvenience",["screen"]="bags"},title="아이템 파괴 자동 입력",id="generalConvenience///////아이템 파괴 자동 입력"},
  {route={["module"]="generalConvenience",["screen"]="bags"},title="이미 습득한 아이템 표시",id="generalConvenience///////이미 습득한 아이템 표시"},
  {route={["module"]="generalConvenience",["screen"]="bags"},title="착용 아이템 레벨 표시",id="generalConvenience///////착용 아이템 레벨 표시"},
  {route={["module"]="generalConvenience",["screen"]="bags"},title="퀘스트 보상 최고 판매가 표시",id="generalConvenience///////퀘스트 보상 최고 판매가 표시"},
  {route={["module"]="generalConvenience",["screen"]="merchant"},title="상인 판매목록 확장",id="generalConvenience///////상인 판매목록 확장"},
  {route={["module"]="generalConvenience",["screen"]="merchant"},title="자동 수리",id="generalConvenience///////자동 수리"},
  {route={["module"]="generalConvenience",["screen"]="merchant"},title="잡템 자동 판매",id="generalConvenience///////잡템 자동 판매"},
  {route={["module"]="generalConvenience",["screen"]="decline"},title="결투 요청",id="generalConvenience///////결투 요청"},
  {route={["module"]="generalConvenience",["screen"]="decline"},title="길드 초대",id="generalConvenience///////길드 초대"},
  {route={["module"]="generalConvenience",["screen"]="decline"},title="파티 초대",id="generalConvenience///////파티 초대"},
  {route={["module"]="convenienceParty",["screen"]="party"},title="Alt+좌클릭 파티 초대",id="convenienceParty///////Alt+좌클릭 파티 초대"},
  {route={["module"]="convenienceParty",["screen"]="party",["section"]="파티 버튼"},title="파티 버튼 표시",id="convenienceParty//////파티 버튼/파티 버튼 표시"},
  {route={["module"]="convenienceParty",["screen"]="party",["section"]="파티 자동 인사"},title="파티 자동 인사",id="convenienceParty//////파티 자동 인사/파티 자동 인사"},
  {route={["module"]="convenienceParty",["screen"]="party",["section"]="파티 자동 인사"},title="공격대 자동 인사",id="convenienceParty//////파티 자동 인사/공격대 자동 인사"},
  {route={["module"]="buffReminder",["screen"]="buff",["section"]="음식·포만감"},title="음식 알림 사용",id="buffReminder//////음식·포만감/음식 알림 사용"},
  {route={["module"]="buffReminder",["screen"]="buff",["section"]="버프 등록"},title="침낭 버프",id="buffReminder//////버프 등록/침낭 버프"},
  {route={["module"]="buffReminder",["screen"]="buff",["section"]="충분한 휴식·침낭"},title="침낭 버프 만료 알림",id="buffReminder//////충분한 휴식·침낭/침낭 버프 만료 알림"},
  {route={["module"]="professions",["screen"]="professions",["section"]="표시 설정"},title="부캐 전문기술 표시",id="professions//////표시 설정/부캐 전문기술 표시"},
  {route={["module"]="professions",["screen"]="professions",["section"]="숙련 단계 안내"},title="숙련 단계 안내",id="professions//////숙련 단계 안내/숙련 단계 안내"},
  {route={["module"]="tooltip",["screen"]="weaponGuide",["section"]="표시 정보"},title="무기 전문가 정보",id="tooltip//////표시 정보/무기 전문가 정보"},
  {route={["module"]="clock",["screen"]="clock",["section"]="표시 정보"},title="소지금",id="clock//////표시 정보/소지금"},
  {route={["module"]="clock",["screen"]="clock",["section"]="길드 접속"},title="길드 접속 표시",id="clock//////길드 접속/길드 접속 표시"},
  {route={["module"]="clock",["screen"]="timeTools",["section"]="알람·타이머·스톱워치"},title="스톱워치 열기",id="clock//////알람·타이머·스톱워치/스톱워치 열기"},
  {route={["module"]="clock",["screen"]="timeTools",["section"]="알람·타이머·스톱워치"},title="알람 열기",id="clock//////알람·타이머·스톱워치/알람 열기"},
  {route={["module"]="clock",["screen"]="timeTools",["section"]="알람·타이머·스톱워치"},title="타이머 열기",id="clock//////알람·타이머·스톱워치/타이머 열기"},
  {route={["module"]="todo",["screen"]="note",["section"]="체크리스트 네비게이션"},title="네비게이션 연결",id="todo//////체크리스트 네비게이션/네비게이션 연결"},
  {route={["module"]="experienceBar",["screen"]="experience"},title="완료 퀘스트 경험치 표시",id="experienceBar///////완료 퀘스트 경험치 표시"},
  {route={["module"]="objectHighlight",["screen"]="highlight",["section"]="채집 오브젝트 강조"},title="채집 오브젝트 강조 사용",id="objectHighlight//////채집 오브젝트 강조/채집 오브젝트 강조 사용"},
  {route={["module"]="range",["screen"]="range",["section"]="마우스오버 거리 측정"},title="마우스오버 거리 측정 사용",id="range//////마우스오버 거리 측정/마우스오버 거리 측정 사용"},
}
local noScreen={modules=true,chat=true,communication=true,weaponGuide=true,party_frames=true,highlight=true}
local function copy(t) local p={};for k,v in pairs(t or {}) do p[k]=v end;return p end
function N:BuildFeatureSearch()
  if self.searchEntryRoles or not R.screens then return end
  self.searchEntryRoles={}
  local function entry(route,title,kind,key,id,wholeScreen)
    id=id or self:ID(route,title)
    local role={kind=kind,key=key,screen=R:ScreenFor(route,title).id,wholeScreen=wholeScreen==true}
    self.searchEntryRoles[id]=role
    local item=self:Register(route,title)
    item.searchEntry=role
    return item
  end
  -- Whole-screen entries use existing menu names. They are search shortcuts,
  -- not new settings pages, controls, toggles or diagnostic catalog entries.
  for _,id in ipairs(R.screenOrder) do
    local view=R.screens[id]
    if not noScreen[id] then
      local route=R:ScreenRoute(view);route.id="search.screen."..id
      route.scope=view.scope
      entry(route,id=="party_common" and view.family or view.title,"screen",id,route.id,true)
    end
  end
  for _,spec in ipairs(controls) do
    local view=R.screens[spec.route.screen]
    if view and K.ModuleRegistry.entries[spec.route.module] then
      local item=entry(copy(spec.route),spec.title,"feature",spec.id,spec.id)
      local role=self.searchEntryRoles[item.id]
      role.searchLabel=spec.searchLabel;role.searchAliases=spec.searchAliases
      self:Register(item.route,spec.title)
    end
  end
  -- Management toggles remain in their real UI, not search results. Add old
  -- module menu names to existing real settings representatives instead.
  local preferred={chat="convenienceChat///////말머리 사용",communication="generalConvenience///////기본 대화창 편의",
    highlight="objectHighlight//////채집 오브젝트 강조/채집 오브젝트 강조 사용",
    weaponGuide="tooltip//////표시 정보/무기 전문가 정보"}
  for _,screenID in ipairs(R.screenOrder) do
    local view=R.screens[screenID]
    local id=preferred[screenID] or "search.screen."..screenID
    local item=self.items[id];local role=self.searchEntryRoles[id]
    if item and role and view.key and R.defaultScreens[view.key]==screenID then
      local meta=R.modules[view.key]
      if meta then
        role.searchAliases=(role.searchAliases or "").." "..meta.title
        self:Register(item.route,item.logicalTitle)
      end
    end
  end
  -- Locked experimental modules retain their existing access checks and tab.
  for tab,meta in pairs(R.groups.labs or {}) do
    local key=meta.key or meta.owner
    if key and K.ModuleRegistry.entries[key] and R.screens.labs then
      local route={module=key,screen="labs",tab=tab,id="search.lab."..key}
      entry(route,meta.title,"screen","lab."..key,route.id)
    end
  end
end

