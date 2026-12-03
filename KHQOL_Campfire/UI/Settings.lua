local KHQOL=_G.KHQOL
local UI=KHQOL.UI
local function campfireSettings(content,y)
  local cfa=KHQOL.modules.campfire
  local b=UI:CreateBuilder(content,y)
  b:Section("알림 간격")
  b:Slider("야영 효과 획득 후 재알림 지연",5,30,5,function() return cfa:GetRediscoveryDelay()/60 end,function(v) if not KHQOL.IsPublicNumber(v) then return end;cfa.db.rediscoveryDelay=math.max(5,math.min(30,math.floor(v/5+.5)*5))*60; if cfa.benefitAcquiredAt then cfa:ScheduleRediscovery() end end,function(v) return v.."분" end)
  b:Description("야영 효과를 얻은 뒤 이 시간 동안 모닥불 발견 알림을 숨깁니다. 5~30분, 5분 단위이며 신규 기본값은 10분입니다. 기존 범위 밖 값은 실행 시 새 범위에 맞춰 사용합니다.")
  b:Section("획득 알림음")
  b:Checkbox("버프 획득 알림음",function() return cfa.db.gainSound~=false end,function(v) cfa.db.gainSound=v;KHQOL.BuffGainSound:Reset("campfire") end)
  b:Button("획득 알림음 미리듣기",function() local ok,why=KHQOL.BuffGainSound:Play(true);if not ok then cfa:Print(why) end end)
  b:Section("위치")
  b:PositionLock("위치 잠금",function() return cfa.db.locked end,function(on)
    cfa.db.locked=on
    if on then cfa:HideDiscovery()
    else cfa.ui.discovery:Show(); cfa.ui.complete:Hide(); cfa:ApplyLayout() end
  end)
  b:Description("위치 잠금을 해제하면 아이콘과 문구를 미리 보고 드래그로 이동할 수 있습니다.")
  b:Button("위치 초기화",function()
    cfa.db.position={point="CENTER",x=0,y=80}
    cfa.ui.root:ClearAllPoints(); cfa.ui.root:SetPoint("CENTER",UIParent,"CENTER",0,80)
  end)
  b:Section("알림 모양")
  b:Slider("아이콘 크기",cfa.ICON_MIN,cfa.ICON_MAX,cfa.ICON_STEP,function() return cfa:NormalizeIconSize(cfa.db.iconSize) end,function(v)
    cfa.db.iconSize=cfa:NormalizeIconSize(v);cfa:ApplyLayout()
  end,function(v) return v.." px" end)
  b:Slider("글자 크기",40,70,5,function() return cfa.db.fontSize end,function(v) cfa.db.fontSize=v; cfa:ApplyLayout() end,function(v) return v.." px" end)
  b:Section("알림 문구")
  local input=b:Edit("표시할 문구",function() return cfa.db.message or "모닥불 발견!" end,function(v) cfa.db.message=v; cfa:ApplyLayout() end)
  b:Button("적용",function() cfa.db.message=input:GetText(); input:ClearFocus(); cfa:ApplyLayout() end,86)
  b:Description("Enter·다른 항목 클릭 또는 적용 버튼으로 문구를 반영합니다. ESC는 입력 중인 내용을 취소합니다.",true)
  b:Section("모닥불 좌표 진단")
  b:Description("X/Y 좌표계는 인게임 검증 전입니다. 방향 화살표는 보류하며 기존 거리 표시만 유지합니다. /cfa coords 표본명으로 정지·회전·이동 표본을 비교하세요.",true)
  b:Button("현재 좌표 진단",function() cfa:DiagnoseCampfireCoordinates("설정") end)
  b:Button("최근 진단 표본 출력",function() cfa:PrintCoordinateSamples() end)
  return b.y
end

KHQOL.AlertSettings:RegisterTab("campfire",nil,campfireSettings)
