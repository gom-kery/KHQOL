local KHQOL=_G.KHQOL
local UI=KHQOL.UI
local Threat=KHQOL.modules.threat
function Threat:BuildSettings(content,y)
  local db=self:GetDB(); local b=KHQOL.UI:CreateBuilder(content,y)
  local function change(key,v) db[key]=v; self:Changed() end
  b:Section("어그로 표시")
  b:Description("현재 선택한 적 한 마리에 대한 내 Threat를 화면 독립 표시창에 보여줍니다.")
  b:Dropdown("표시 방식",{{value="percent",text="퍼센트 (권장)"},{value="value",text="누적 수치"},{value="both",text="수치 + 퍼센트"}},function() return db.displayMode end,function(v) change("displayMode",v) end)
  b:Slider("글씨 크기",10,24,1,function() return db.fontSize end,function(v) change("fontSize",v) end,function(v) return v.." px" end)
  b:Checkbox("어그로 위험도 색상",function() return db.colorByStatus end,function(v) change("colorByStatus",v) end)
  b:Checkbox("대상명 표시",function() return db.showTargetName end,function(v) change("showTargetName",v) end)
  b:Checkbox("하단 어그로 안내 표시",function() return db.showThreatHint end,function(v) change("showThreatHint",v) end)
  b:Description("100%는 어그로 전환 기준입니다. 70%부터 주의(노랑), 90%부터 위험(주황), 어그로 보유 중은 빨강입니다.")
  b:Description("70%와 90%는 안내 구간입니다. 게임의 전환 비율을 확인할 수 없으면 퍼센트 표시를 숨깁니다.")
  b:Section("인스턴스 내 위협 수치 설정")
  local function roleCheckbox(title,key)
    local theme=KHQOL.UI.Theme
    local x,y,width=b:Cell("instance-role",3,theme.RowHeight+theme.RowGap)
    local control=KHQOL.UI:CreateCheckbox(content,title,x,y,function() return db[key] end,function(v) change(key,v) end)
    control.text:SetWidth(width-theme.CheckboxSize-theme.CheckboxLabelGap)
  end
  roleCheckbox("탱","instanceTankEnabled")
  roleCheckbox("딜","instanceDamageEnabled")
  roleCheckbox("힐","instanceHealerEnabled")
  b:Description("던전·레이드에서 체크한 역할일 때만 위협 수치·아이콘·음성을 사용합니다. 기본은 탱 OFF, 딜·힐 ON입니다.")
  b:Dropdown("역할 판정",{{value="AUTO",text="자동 (파티 역할 / 전문화)"},{value="TANK",text="탱"},{value="DAMAGER",text="딜"},{value="HEALER",text="힐"}},function() return db.instanceRole end,function(v) change("instanceRole",v) end)
  b:Description("자동 인식이 안 되면 역할을 직접 선택하세요. 역할 미확인 시에는 숨기며, 세 역할을 모두 체크하면 표시합니다.")
  b:Description("필드의 기존 표시 조건은 유지합니다. 이동 앵커와 가상 테스트는 역할 설정과 관계없이 사용할 수 있습니다.")
  b:Section("위치")
  b:PositionLock("위치 잠금",function() return db.locked end,function(v) change("locked",v) end)
  b:Description("잠금을 풀면 이동 영역이 표시됩니다. 원하는 곳으로 드래그한 뒤 다시 잠그세요.")
  local function setCoordinate(axis,v)
    v=tonumber(v)
    if v and v==v and v~=math.huge and v~=-math.huge then
      if self.dragging then self:SavePosition() end
      db.position[axis]=math.max(-5000,math.min(5000,v)); self:Changed()
    end
  end
  b:Edit("X 위치 (Enter로 저장)",function() return string.format("%.0f",db.position.x) end,function(v) setCoordinate("x",v) end)
  b:Edit("Y 위치 (Enter로 저장)",function() return string.format("%.0f",db.position.y) end,function(v) setCoordinate("y",v) end)
  b:Button("위치 초기화",function() self:ResetPosition(); self:RefreshControls() end)
  b:Description("기본 위치는 화면 중앙에서 아래 120입니다. X는 오른쪽, Y는 위쪽이 양수입니다.")
  b:Section("위협 수준 알림")
  b:Checkbox("위협 아이콘 표시",function() return db.iconEnabled end,function(v) change("iconEnabled",v) end)
  b:Checkbox("주의 단계에서도 아이콘 표시",function() return db.showCautionIcon end,function(v) change("showCautionIcon",v) end,function() return db.iconEnabled end)
  b:Slider("아이콘 크기",12,32,1,function() return db.iconSize end,function(v) change("iconSize",v) end,function(v) return v.." px" end,function() return db.iconEnabled end)
  b:Dropdown("아이콘 위치",{{value="LEFT",text="수치 앞"},{value="TOP",text="수치 위"}},function() return db.iconPosition end,function(v) change("iconPosition",v) end,function() return db.iconEnabled end)
  b:Description("기본은 위험 + 어그로 보유 단계입니다. 주의 단계는 선택할 수 있으며, 여유 단계에서는 아이콘을 숨깁니다.")
  b:Checkbox("어그로 95% 경고 음성",function() return db.aggroSoundEnabled end,function(v) change("aggroSoundEnabled",v) end)
  b:Description("전투 중 95% 이상 도달 시 한 번 재생합니다. 처음부터 어그로를 보유한 경우와 가상 테스트는 제외합니다.",true)
  b:Description("음량은 와우 소리 설정의 대화 음량으로 조절합니다. 95% 미만으로 내려갔다가 다시 도달하면 재생합니다.")
  b:Section("솔로 표시")
  b:Flush()
  b:Checkbox("사냥꾼 / 흑마법사 + 소환수 보유 시 활성",function() return db.soloPetEnabled end,function(v) change("soloPetEnabled",v) end)
  b:Flush()
  b:Description("파티/공격대 또는 허용된 솔로 펫 조건에서 전투 중에만 실제 데이터를 갱신합니다.",true)
  b:Section("테스트 / 진단")
  b:Button("어그로 표시 테스트 / 종료",function() self:ToggleTest() end)
  b:Button("현재 상태 출력",function() self:PrintStatus() end)
  for s=0,3 do
    local testStatus=s
    b:Button(({"여유","주의","위험","어그로 보유"})[s+1].." 표시 테스트",function() self:TestStatus(testStatus) end)
  end
  b:Description("테스트는 실제 표시 위치에 가상 데이터를 띄웁니다. 테스트 중 실제 Threat 조회와 반복 갱신은 중지합니다.")
  b:Description("퍼센트는 게임의 어그로 전환 기준 대비 비율입니다. 진단: /khqol threat debug. 누적 수치는 API 원시 단위입니다.")
  content:HookScript("OnHide",function()
    if KHQOL.PositionEditor and KHQOL.PositionEditor.active then return end
    if self.dragging then self:SavePosition() end
    self.testing=false; self:Changed()
  end)
  return b.y
end
KHQOL.AlertSettings:RegisterTab("threat",nil,function(content,y) return KHQOL.modules.threat:BuildSettings(content,y) end)
