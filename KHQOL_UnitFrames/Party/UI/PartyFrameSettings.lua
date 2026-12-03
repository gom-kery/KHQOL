local _,package=...
if not package.loadParty then return end
local _,K=...
K = assert(_G.KHQOL, "Install and enable the KHQOL core addon.")
local M=K.modules.partyFrames
local UI=K.UI
local function integer(v) return string.format("%d",v) end
local function message(ok,why)
  M.inputReason=not ok and why or nil;M:RefreshStatus()
end
local function scopeNotice(content,b)
  local label=b:Description("",true)
  content.uiControls[#content.uiControls+1]={Refresh=function()
    label:SetText("프레임 프로필: "..M:ActiveFrameProfile().." · 계정 공용 표시·배치")
  end}
end
local function refreshProfiles()
  if M.profileContent then UI:Refresh(M.profileContent) end
  if M.settingsContent then UI:Refresh(M.settingsContent) end
  if M.commonContent then UI:Refresh(M.commonContent) end
  if M.auraContent then UI:Refresh(M.auraContent) end
end
K.PartyFrameSettings=UI:NewSettingsGroup("partyFrames")
StaticPopupDialogs.KHQOL_DELETE_PARTY_PROFILE={text="계정 공용 파티·공격대 프로필 '%s'를 삭제하시겠습니까?\n이 프로필을 사용하는 다른 캐릭터에도 반영됩니다.",button1="삭제",button2=CANCEL,
  OnAccept=function(_,data)
    if not data or data.generation~=K.profileGeneration or data.store~=M:FrameProfileStore().frameProfiles then return end
    message(M:DeleteFrameProfile(data.name));refreshProfiles()
  end,timeout=0,whileDead=1,hideOnEscape=1}
function M:BuildRoleSettings(content,y)
  local b=UI:CreateBuilder(content,y)
  content.settingsRoute={module="partyFrames",tab="roles",scope="계정 공용 프레임 프로필"}
  scopeNotice(content,b)
  self.profileNotice=b:Description("",true)
  b:Section("클릭 시전")
  b:Button("마법책에서 휠 주문 등록",function() M:OpenWheelSpellBook() end)
  b:Button("게임 클릭 시전 설정",function() message(M:OpenClickSettings()) end,nil,function() return K.PublicCall(InCombatLockdown)~=true end)
  content.settingsRoute={module="partyFrames",tab="roles",scope="캐릭터별"}
  b:Checkbox("프레임 안 휠 시전 사용",function() return M:GetCharacterDB().wheelEnabled end,function(v) M:GetCharacterDB().wheelEnabled=v;M:RequestApply() end)
  for _,direction in ipairs({"up","down"}) do
    local which=direction
    b:Edit(direction=="up" and "휠 업 주문 이름 / ID" or "휠 다운 주문 이름 / ID",function() local id=M:GetCharacterDB()[which];return id>0 and tostring(id) or "" end,function(v) M:SetWheelSpell(which,v);content:RefreshTab() end)
    content[direction.."SpellLabel"]=b:Description(self:SpellLabel(direction),true)
  end
  for _,direction in ipairs({"up","down"}) do
    local which=direction
    b:Edit(which=="up" and "Shift 휠 업 주문 이름 / ID" or "Shift 휠 다운 주문 이름 / ID",function() local id=M:GetWheelSpell(which,"shift");return id>0 and tostring(id) or "" end,function(v) M:SetWheelSpell(which,v,"shift");content:RefreshTab() end)
    local label=b:Description("",true)
    content.uiControls[#content.uiControls+1]={Refresh=function() label:SetText(M:SpellLabel(which,"shift")) end}
  end
  b:Description("마법책의 KHQOL 스킬 설정 → 휠 클릭 시전에서 보조키 없음/Shift를 고르고 주문을 등록하세요. 네 조합은 캐릭터별로 저장하며 역할 프로필을 변경해도 유지합니다. 입력란을 비우면 해당 조합만 해제합니다.",true)
  b:Description("휠 시전은 이 모듈의 파티·공격대 프레임 전용입니다. 별도의 기본 플레이어 프레임에는 연결되지 않으며 게임의 마우스를 올려 시전 옵션과 별개입니다.",true)
  function content:RefreshTab()
    self.upSpellLabel:SetText(M:SpellLabel("up"));self.downSpellLabel:SetText(M:SpellLabel("down"));M:RefreshStatus()
  end
  content.settingsRoute={module="partyFrames",tab="roles",scope="계정 공용 프레임 프로필"}
  b:Section("역할 프로필")
  b:Description("탱커·딜러·힐러별로 표시와 배치를 저장합니다. 각 프로필에는 파티와 10·20·40인 공격대 설정이 함께 들어 있습니다.",true)
  content.settingsRoute={module="partyFrames",tab="roles",scope="캐릭터별 프로필 선택"}
  local profiles=b:Dropdown("사용할 프레임 프로필",function() return M:FrameProfileOptions() end,function() return M:ActiveFrameProfile() end,function(name)
    message(M:SelectFrameProfile(name));refreshProfiles()
  end)
  profiles.profileCommand=true
  b:Checkbox("역할에 따라 탱커·딜러·힐러 프로필 자동 선택",function() return M:GetCharacterDB().autoRoleProfile==true end,function(v)
    M:CloseLivePreview();M:GetCharacterDB().autoRoleProfile=v;M:RequestApply();refreshProfiles()
  end)
  content.settingsRoute={module="partyFrames",tab="roles",scope="계정 공용 프레임 프로필"}
  local input=b:Edit("새 프레임 프로필 이름",nil,nil);input:SetMaxLetters(24)
  local function create(duplicate)
    local ok,why=M:CreateFrameProfile(input:GetText(),duplicate);message(ok,why)
    if ok then input:SetText("");input:ClearFocus();refreshProfiles() end
  end
  b:Flush();b:Button("현재 프레임 프로필 복사",function() create(true) end);b:Button("기본값으로 생성",function() create(false) end)
  local remove=b:Dropdown("프레임 프로필 삭제",function() return M:FrameProfileOptions(true) end,function() return "" end,function(name)
    if name=="" then return end
    local ok,why=M:CanChangeFrameProfile();if not ok then message(ok,why);return end
    StaticPopup_Show("KHQOL_DELETE_PARTY_PROFILE",name,nil,{name=name,generation=K.profileGeneration,store=M:FrameProfileStore().frameProfiles})
  end)
  remove.profileCommand=true
  b:Description("프레임 프로필 목록과 표시·배치는 계정 공용이며 KHQOL 전체 프로필과 별도로 유지합니다. 선택한 프로필과 역할 자동 선택은 캐릭터별로 유지합니다. 자동 선택은 게임의 지정 역할을 사용하고, 역할이 없으면 직접 선택한 프로필을 사용합니다. 프로필 생성·선택·삭제는 전투 종료 후 가능합니다.",true)
  b:Description("모듈 사용 여부는 KHQOL 전체 프로필에 저장합니다. 휠 주문은 캐릭터별로 저장하며 역할 프로필을 바꾸어도 유지합니다.",true)
  self.profileContent=content;content.profileControls={active=profiles,input=input,remove=remove}
  return b.y
end
function M:BuildSettings(content,y)
  local b=UI:CreateBuilder(content,y)
  content.settingsRoute={module="partyFrames",tab="frames",scope="계정 공용 프레임 프로필"}
  scopeNotice(content,b)
  b:Section("크기·위치·배치")
  for _,kind in ipairs({"party","raid"}) do local key=kind
    b:PositionLock(key=="party" and "파티 위치 잠금" or "공격대 위치 잠금",function() return M:GetDB().positionLocks[key] end,function(v)
      if K.PositionAnchors then K.PositionAnchors:FinishDrags("partyFrames") end
      M:GetDB().positionLocks[key]=v
    end,nil,key=="party" and "파티" or "공격대")
  end
  b:Description("역할별 프레임 프로필 · 변경은 즉시 저장됩니다. 미리보기를 종료해도 되돌리지 않습니다.",true)
  self.statusLabel=b:Description("",true)
  b:Dropdown("편집할 프레임",self.layoutOptions,function() return M.editedLayout or "party" end,function(v) M:SetEditedLayout(v) end)
  local preview=b:Button("미리보기",function() if M.livePreview then M:CloseLivePreview() else message(M:OpenLivePreview()) end end)
  preview.ignoreModuleEnabled=true;preview.navigationOnly=true;content.previewButton=preview

  local function get(key) return M:GetDB()[M.editedLayout or "party"][key] end
  local function write(key,value) M:GetDB()[M.editedLayout or "party"][key]=value;M:RequestApply() end
  local function raid() return (M.editedLayout or "party")~="party" end
  b:Slider("프레임 폭",80,320,1,function() return get("width") end,function(v) write("width",v) end,integer)
  b:Slider("프레임 높이",28,100,1,function() return get("height") end,function(v) write("height",v) end,integer)
  b:Slider("인원 사이 간격",0,24,1,function() return get("gap") end,function(v) write("gap",v) end,integer)
  b:Dropdown("프레임 정렬",{{value="VERTICAL",text="세로"},{value="HORIZONTAL",text="가로"}},function() return get("orientation") end,function(v) write("orientation",v) end)
  b:Dropdown("기준점",self.anchorOptions,function() return get("point") end,function(v) M:SetLayoutAnchor(M.editedLayout or "party",v) end)
  b:Dropdown("1파티 정렬 기준",{{value="LEFT",text="왼쪽 · 1 2 3 →"},{value="RIGHT",text="오른쪽 · ← 3 2 1"}},function() return get("groupAnchor") end,function(v) write("groupAnchor",v) end)
  b:Slider("X 좌표",-3000,3000,1,function() return get("x") end,function(v) write("x",v) end,integer)
  b:Slider("Y 좌표",-3000,3000,1,function() return get("y") end,function(v) write("y",v) end,integer)
  b:Description("좌표는 선택한 화면 기준점에서의 거리입니다. X는 오른쪽, Y는 위쪽이 +입니다. 기준점을 바꾸면 X·Y를 0으로 맞춥니다. 오른쪽 위 + 오른쪽 정렬 + X 0으로 화면 오른쪽 끝에 붙일 수 있습니다.")
  b:Dropdown("한 줄의 하위 그룹 수",function()
    local options={};for i=1,M:MaxLayoutGroups(M.editedLayout or "party") do options[#options+1]={value=i,text=tostring(i)} end;return options
  end,function() return get("groupsPerRow") or 1 end,function(v) write("groupsPerRow",v) end,raid)
  b:Slider("파티 사이 가로 간격",0,100,1,function() return get("groupGapX") or 0 end,function(v) write("groupGapX",v) end,integer,raid)
  b:Slider("파티 사이 세로 간격",0,100,1,function() return get("groupGapY") or 0 end,function(v) write("groupGapY",v) end,integer,raid)
  b:Description("공격대 인원에 따라 6~10인 → 10인, 11~20인 → 20인, 21~40인 → 40인 설정을 자동 적용합니다. 5인 이하의 공격대도 10인 설정을 사용합니다. 빈 파티 자리는 줄여 배치하며 실제 파티 번호는 유지합니다. 전투 중 배치 변경은 전투 종료 후 적용합니다.")
  self.settingsContent=content
  return b.y
end
function M:BuildCommonSettings(content,y)
  local b=UI:CreateBuilder(content,y)
  content.settingsRoute={module="partyFrames",tab="common",scope="계정 공용 프레임 프로필"}
  scopeNotice(content,b)
  local function set(key,value) M:GetDB()[key]=value;M:RequestApply() end
  self.commonStatusLabel=b:Description("",true)
  b:Section("공통 표시")
  b:Description("선택한 역할별 프레임 프로필의 파티·공격대에 공통 적용합니다.",true)
  b:Checkbox("솔로에서도 표시",function() return M:GetDB().showSolo end,function(v) set("showSolo",v) end)
  b:Slider("글자 크기",10,24,1,function() return M:GetDB().fontSize end,function(v) set("fontSize",v) end,integer)
  local range=b:Checkbox("사거리 밖 흐리게 표시",function() return M:GetDB().fadeOutOfRange end,function(v) set("fadeOutOfRange",v) end)
  UI:AttachTooltip(range,"사거리 밖 흐리게 표시","게임의 우호 그룹 유닛 UnitInRange 판정이 공개되고 확인된 경우에만 50%로 흐립니다. 특정 주문의 치유 가능 거리나 고정 미터값이 아닙니다. 비밀값·판정 불가·오프라인·사망 시 추가 흐림을 해제합니다.")
  b:Section("체력·자원 바")
  local function shared() return K:GetClassHealthSettings() end
  b:Checkbox("직업 색상 적용",function() return shared().enabled end,function(v) shared().enabled=v;K:RefreshClassHealthColors() end)
  b:Dropdown("색상 스타일",{{value="dark",text="어둡게 (-10%)"},{value="bright",text="밝게 (+10%)"}},
    function() return shared().style end,function(v) shared().style=v;K:RefreshClassHealthColors() end,function() return shared().enabled end)
  b:Description("플레이어·대상·대상의 대상·주시와 같은 공통 색상 설정입니다. 켜면 파티/공격대에도 동일하게 적용하고 체력 그라데이션보다 우선합니다. 기존 그라데이션 설정은 보존됩니다.")
  b:Color("체력 바 배경 색·투명도",function() local c=M:GetDB().background;return c.r,c.g,c.b,c.a end,function(r,g,blue,a)
    set("background",{r=r,g=g,b=blue,a=a})
  end,nil,nil,true)
  b:Checkbox("체력 수치 표시",function() return M:GetDB().showHealth end,function(v) set("showHealth",v) end)
  b:Checkbox("낮은 체력일수록 빨간색으로 표시",function() return M:GetDB().healthGradient end,function(v) set("healthGradient",v) end)
  b:Description("체력은 직업 색에서 빨간색(#FF0000)으로 변하고, 사망 시 #353535로 표시합니다. 사망·자리 비움·오프라인 문구는 체력 수치를 꺼도 표시합니다.")
  b:Checkbox("자원 바 표시",function() return M:GetDB().showPower end,function(v) set("showPower",v) end)
  b:Slider("자원 바 높이",1,24,1,function() return M:GetDB().powerHeight end,function(v) set("powerHeight",v) end,integer)
  local function placement(title,key,sized)
    b:Section(title)
    local function read(field) return M:GetDB()[key][field] end
    local function change(field,value) M:GetDB()[key][field]=value;M:RequestApply() end
    b:Dropdown(title.." 기준점",M.anchorOptions,function() return read("point") end,function(v) change("point",v) end)
    if sized then b:Slider(title.." 크기",8,40,1,function() return read("size") end,function(v) change("size",v) end,integer) end
    b:Slider(title.." X",-300,300,1,function() return read("x") end,function(v) change("x",v) end,integer)
    b:Slider(title.." Y",-300,300,1,function() return read("y") end,function(v) change("y",v) end,integer)
  end
  placement("닉네임 위치","namePosition")
  placement("체력 텍스트 위치","healthPosition")
  b:Checkbox("대상 징표 표시",function() return M:GetDB().showMarker end,function(v) set("showMarker",v) end)
  placement("대상 징표","markerPosition",true)
  b:Checkbox("역할 마크 표시",function() return M:GetDB().showRole end,function(v) set("showRole",v) end)
  placement("역할 마크","rolePosition",true)
  self.commonContent=content
  return b.y
end
K.ModuleRegistry:Register("partyFrames",{
  profile=true,defaultEnabled=false,defaults=function(m) return m.defaults end,
  initialize=function(m) m:Initialize() end,setEnabled=function(m,on) m:SetEnabled(on) end,
  profileChanged=function(m) m:CancelPreview() end,applyProfile=function(m) m:GetDB() end,
  resetProfile=function(m) m:ResetFrameProfile() end,
  resetScope=function() return "현재 계정 공용 파티·공격대 역할 프로필의 표시·배치를 초기화합니다. 이 프로필을 사용하는 다른 캐릭터에도 반영됩니다. 다른 프로필과 캐릭터 휠 주문은 유지합니다." end,
  positions=function(m,focus) return m:PositionTargets(focus) end,
  settings={group="partyFrames",id="common",title="파티·공격대",tabTitle="공통",description="파티·공격대의 체력·자원·이름·징표와 역할 표시를 설정합니다.",
    commands={"party","raid"},positions=true,build=function(content,y) return M:BuildCommonSettings(content,y) end,
    subtabs={{id="frames",title="파티·공격대",description="파티·공격대 크기·위치·배치를 설정합니다.",build=function(content,y) return M:BuildSettings(content,y) end},
      {id="auras",title="버프·디버프",description="디버프 아이콘·종류별 체력 색상·보호막 오버레이와 미리보기를 설정합니다.",build=function(content,y) return M:BuildAuraSettings(content,y) end},
      {id="roles",title="프로필",description="클릭 시전과 탱커·딜러·힐러별 프레임 프로필을 설정합니다.",build=function(content,y) return M:BuildRoleSettings(content,y) end}},
    search={{title="파티·공격대 공통 표시",description="체력·자원·이름·징표·역할 마크",aliases="health power name marker 공통",route={tab="common"}},
      {title="직업 색상 적용",description="플레이어·대상·대상의 대상·주시와 같은 공통 직업 색상·어둡게·밝게",aliases="class color 직업 색상 스타일",route={tab="common"}},
      {title="파티·공격대 버프·디버프",description="디버프 위치·저주·질병·마법·독·출혈 색상과 보호막",aliases="aura debuff absorb shield 보호막 디버프",route={tab="auras"}},
      {title="파티·공격대 프레임",description="솔로 표시, 기준점, 미리보기, 체력·징표·디버프와 10·20·40인 배치",aliases="party raid solo 파티 공격대 솔로",route={tab="frames"}},
      {title="역할 프로필",description="파티·공격대 전용 프로필과 역할 자동 선택",aliases="role profile tank healer dps 탱 딜 힐",route={tab="roles"}},
      {title="프레임 전용 휠 시전",description="마법책 드래그로 휠 업·다운 주문 등록",aliases="wheel 휠 클릭 시전 클릭 캐스팅",route={tab="roles",scope="캐릭터별"}}}},
})
