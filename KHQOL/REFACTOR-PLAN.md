# KHQOL 1.12.0.5 유지보수 계획

## 기준선과 작업 위치

- 기준: 1.12.0.2 Full, SHA-256 `1b82668bc876287934f5b573266e998c422597db755f2492051506ad1cff97a0`, 5,490,559 bytes. DevTools 0.4.0 / Interface 16001.
- 원본: 프로젝트의 `outputs/KHQOL-1.12.0.2-Highlight-Sleep/KHQOL-1.12.0.2-Full.zip`. 기존 `work-1.12.0.2-highlight/full`과 새로 추출한 복사본의 파일 해시를 대조한다.
- 수정: 프로젝트의 `work-1.12.0.5-refactor/full`. 이 경로는 테스트용 소스/설치 트리이며 실제 게임 AddOns 또는 WTF와 연결하지 않는다. 전체 프로젝트와 sources/는 원래 상태를 유지한다.
- 원래 프로젝트는 Git 저장소가 아니다. 별도 복사본에 로컬 브랜치 `refactor/1.12.0.5`, 기준 커밋 `06d337805350253eebe2ff2225eee99912bb352b`을 만들었다. Git 메타데이터는 소스 트리 바깥에 둔다. 원격 push는 하지 않는다.
- 참고 커밋 `80d90e80dd474afe65b20abdc397e3881637209b`의 Bootstrap/UI blob ID는 로컬 기준 커밋과 일치한다. 이 부분 대조를 저장소 전체와 ZIP의 바이트 동일성으로 확대하지 않는다. 전체 변경 비교 기준은 실제 로컬 ZIP과 manifest다.
- 기준선: 설치 폴더 19개, Lua 274개(직접 TOC 연결 272), XML 8개. 실제 런타임 등록 논리 모듈은 33개. 선택 기능 설치 단위 17개와 코어/독립 DevTools의 관계를 유지한다.

## 데이터 소유권과 보존 계약

| 저장 위치 | 범위/소유자 | 프로필 전환 | 외부 백업 | 초기화/보존 |
| --- | --- | --- | --- | --- |
| KHQOLDB.profiles | 계정 공용 프로필 목록 | 선택 snapshot 적용 | 허용된 설정만 | 기존 생성/복사/삭제 규칙 |
| KHQOLDB.characterProfiles | 캐릭터별 선택 | 해당 캐릭터 이름 갱신 | 캐릭터 선택 제외 | 기본 프로필 삭제 금지 |
| KHQOLDB.modules/프로필 snapshot | 설치 모듈의 외형/설정 | 기존 adapter restore/apply | 전송 schema 허용 키만 | 라이브 중첩 참조 유지, 미설치/미래 키 내부 보존 |
| ForeverClockDB.todo | 계정 공용 콘텐츠 및 프로필 UI 혼재 | noteUI 외형/창/안내 설정만 교체 | 본문/목록/완료/좌표/경로 제외 | 콘텐츠 보존, 기존 clock/todo 초기화 범위 |
| ForeverClockDB.clockTools.alarmMessage | 계정 공용 사용자 문구 | 유지 | 제외 | 문구를 snapshot에 새로 포함하지 않음 |
| ForeverBuffReminderDB.classes.*.buffs | 계정 공용 직업별 등록 목록 | 목록 유지, common/외형은 프로필 | 등록 목록 제외 | 원본 주문 ID/표시 이름 정책 유지 |
| ForeverBuffReminderDB.sleepingBag/food | 현재 전체 프로필 설정 | 반짝임과 무관, 아이콘/만료 알림 값 적용 | 허용 설정 포함 | 1.12.0.2 만료 알림/음식 정책 보존 |
| FRangeDB | 캐릭터별 선언의 주문 + 프로필 외형 혼재 | rangePersonal 주문 필드 유지 | 주문 필드 제외 | 설치/프로필 범위를 합치지 않음 |
| KHQOLResourceSwingDB | legacy 설정/플레이어 보조 및 캐릭터 색상 | 기존 필터/어댑터 적용 | 현재 허용 범위 | UnitFrames만 설치한 보조 표시도 유지 |
| KHQOLPartyCharDB | 캐릭터별 역할 프레임 프로필/휠 주문 | 전체 프로필과 독립인 부분 보존 | 독립 역할 프로필 제외 | 기존 Party adapter 정책 |
| KHQOLMapDB | 계정 공용 미니맵/버튼 | 계정 설정을 덮어쓰지 않음 | 전체 프로필 외부 | 프로필의 모듈 ON/OFF와 분리 |
| 전문기술 캐릭터 레코드/아이템 보호 목록 | 기존 계정/캐릭터 콘텐츠 | 기존 스키마/소유자 유지 | 현재 제외 범위 | 기록/보호 효과 삭제 금지 |
| NPC/발동 목록, KHQOLLabDB journal | 계정 공유 목록·복원 기록 | 기존 adapter 필터와 잠금 적용 | 현재 제외 범위 | 복원 실패·타 애드온 변경 기록 보존 |
| Navigation/타이머/입력 초안 | 세션 | 기존 generation/epoch 취소 | 제외 | 새 저장 데이터로 전환하지 않음 |
| KHQOLDevUsageDB | 독립 DevTools 로컬 사용 기록 | 게임 기능과 독립 | DevTools 기존 정책 | 기본 OFF, 기존 카탈로그 두 사본 유지 |

실제 변수 선언/의존/TOC 순서는 검증 자료 `baseline-structure.json`, 실제 모듈 키/route/profile/variable/callback은 `module-contracts.json`에 기록한다. 알려지지 않은 내부 확장 키 보존은 외부 가져오기 허용과 별개다.

## 초기화·갱신의 현재 책임

1. TOC의 Bootstrap → ModuleRegistry/코어 선언 → Installation → Profiles/ProfileTransfer → UI/설정/Navigation → 각 선택 패키지 등록.
2. VARIABLES_LOADED: PrepareInstallation → Registry.Validate → SettingsRegistry.FinalizeInstallation → InitializeProfiles. 새 설치 여부는 누락값 보정 전에 판정한다.
3. PLAYER_LOGIN: 한 번만 PrepareInstallation/InitializeProfiles, legacy/복원 준비, 미니맵 생성. 기존 지연 콜백에서 ApplyProfileConnections → 모듈 재적용 → AfterApplyProfileConnections → FinishProfileLogin → 위치 적용.
4. 일반 설정: CommitSetting의 settingDepth → setter/모듈 Changed → 최외곽 Changed에서 실제 snapshot 저장·현재 UI 갱신 → generation 검증 지연 표시 갱신.
5. 프로필 선택: 편집 종료/저장 → generation 증가 → Registry.ProfileChanged/CancelWork → snapshot 로드(참조 유지) → 기존 모듈 재적용/위치/UI 갱신. 실패 시 이전 이름·snapshot·런타임 연결 복원.
6. 전투 보류: owner별 최신 Defer 하나, generation/epoch/현재 사용 조건 검증 후 전투 종료 시 최신 DB 적용. 같은 ON 재요청도 Dispatch한다.

## 후보와 결정 기준

| 후보/정의 | 호출자·근거 | 위험 | 검증/결정 |
| --- | --- | --- | --- |
| UI.lua Font~CellBackground, MeasureButtonText | 모든 공통 컨트롤; 외형/캡션/페이지 도입과 입력/저장이 한 파일에 혼합 | 낮음 | UI/SettingsSkin.lua로 본문 그대로 이동. UI 공개 메서드/Theme 참조 유지 |
| UI.lua OpenColorPicker~CreateEditBox | 설정 빌더/슬라이더/프로필 편집 종료; 색상·입력 transaction 책임 | 낮음~중간 | 첫 묶음 통과 후 SettingsInputs.lua로 그대로 이동. 세대/ESC/취소 callback 비교 |
| Profiles.lua copy/replace/PreserveUnknown | Registry/전송/모든 adapter 공유; 순수 값 연산과 정책 혼합 | 낮음 | ProfileValues.lua 선행 로드, 기존 공개 함수와 로컬 별칭 유지. false/0/참조/순환/실패 복원 검증 |
| UI.Changed/CommitSetting/QueueDisplayRefresh | 중첩 저장·비동기 갱신 가능성 | 중간 | 실제 capture/refresh 횟수 비교. 이미 방지된 중복을 최적화라 주장하지 않음 |
| Core 로그인/Profile 초기화의 재적용 | 초기 DB와 기본값 보정의 두 단계 | 중간~높음 | 호출 수를 기록하되 목적이 다른 재적용을 임의 생략하지 않음 |
| Threat.lua BuildSettings | 기존 UI/SettingsTab.lua가 runtime 파일의 builder를 호출; UI 책임의 위치가 분산 | 낮음 | 단계별 통과 후 기존 SettingsTab.lua로만 이동. 별도 runtime 파일/정책 추가 없음 |
| UnitFrameDecor/UnitFrames/Party | 보호 프레임·Native Aura/훅/전투 보류 | 높음 | 일반 게임 실측 없이 깊은 변경 보류. 기존 회귀/ID 비교 유지 |
| Quest Tracker/Navigation | 공유 목적지 우선순위·목록/지도 이벤트 | 높음 | 현재 공유 엔진 유지, 새 driver 금지. 독립적 저위험 분리 이득 미확인으로 보류 |
| Map Buttons/Minimap | 타 애드온 버튼/보호 CVar/훅 복원 | 높음 | 기존 cache/journal 보존. 폴링 속도/훅 구조 변경 보류 |
| ResourceSwing/Tooltip/ChatEnhancement/ClockTools/Todo | 실제 이벤트/애니메이션/입력·저장 상호작용 | 중간~높음 | 길이만으로 분할하지 않음. 실측 재현과 별도 회귀가 필요한 후속 후보 |
| Labs FrameInspector/PerformanceMonitor | 배포 파일은 존재하나 TOC/다른 Lua의 참조 없음 | 높음(활성 정책) | 제외 상태·파일·저장 데이터 보존. 삭제/재활성화하지 않음 |

정적 생명주기 사용 지점 609건은 함수/행/소유 파일 인벤토리이며 609개의 타이머가 동작한다는 뜻이 아니다. 파일 길이/호출 문자열 개수로 CPU 개선을 주장하지 않는다.

## 기준선 오류와 보류 정책

제품 핵심 계약의 기준선 실패 여부는 실행 결과에 기록한다. 처음에는 검증 로더가 AddOns 트리 내부 .git까지 애드온으로 처리한 환경 오류가 있었고, Git 메타데이터를 소스 밖으로 이동한 뒤 기존 36개를 다시 실행했다. 제품 코드 수정으로 숨기지 않았다. 모의 환경은 HookScript/보호 프레임/실제 API를 완전히 구현하지 않으므로 의심되는 중복 훅을 근거 없이 제거하지 않는다.

확인된 제품 기준선 오류 B001: Convenience 미설치(코어만 포함)에서 ProfileTransfer.Schema가 존재하지 않는 buff.food.placement를 접근하여 내보내기가 실패한다. 새로 준비한 최소 환경에서 기존 1.12.0.2로 재현했다. full 설치는 정상이다. UI/값 helper 이동과 분리하여 별도 수정·회귀 검증한다. 미설치 소유자의 food 허용 키를 새로 만들지 않는 nil guard를 사용한다.

## 실제 등록 모듈·설치·경로 대응
| 논리 키 | 설치 소유/경로 선언 | profile/variable/always |
| --- | --- | --- |
| basicUI | KHQOL / interface/basic | True / None / None |
| frameMover | KHQOL / interface/basic | None / None / True |
| nativeAlerts | 코어/해당 소비자 연결 / / | None / None / True |
| castBar | KHQOL / bars/cast | True / None / None |
| campfire | KHQOL_Campfire / alerts/campfire | None / CampfireAlertDB / None |
| clock | KHQOL_Clock / interface/clock | None / ForeverClockDB / None |
| todo | KHQOL_Clock / convenience/note | None / None / None |
| combatStatus | KHQOL_CombatStatus / alerts/combat | True / None / None |
| buffReminder | KHQOL_Convenience / convenience/buff | None / ForeverBuffReminderDB / None |
| itemProtection | 코어/해당 소비자 연결 / labs/itemProtection | None / None / True |
| general | KHQOL_Convenience / / | None / None / True |
| generalConvenience | KHQOL_Convenience / convenience/general | True / None / True |
| chatEnhancement | KHQOL_Convenience / / | None / None / True |
| chatAutomation | KHQOL_Convenience / / | None / None / True |
| convenienceChat | KHQOL_Convenience / convenience/chat | None / None / True |
| convenienceParty | 코어/해당 소비자 연결 / convenience/party | None / None / True |
| professions | KHQOL_Convenience / convenience/professions | True / None / True |
| cursorTrail | KHQOL_CursorTrail / interface/cursor | True / None / None |
| environmentTimer | KHQOL_EnvironmentTimer / bars/environment | True / None / None |
| experienceBar | KHQOL_ExperienceBar / bars/experience | True / None / None |
| procAlert | KHQOL_Labs / labs/proc | True / None / None |
| objectHighlight | KHQOL_Labs / convenience/highlight | True / None / None |
| minimap | KHQOL_Map / minimap/minimap | None / None / None |
| npcAlert | KHQOL_NPCAlert / labs/npc | True / None / None |
| pvpAlert | KHQOL_PvPAlert / labs/pvp | True / None / None |
| questNavigator | KHQOL_QuestNavigator / quest/navigation | True / None / None |
| range | KHQOL_Range / interface/range | None / FRangeDB / None |
| resourceSwing | KHQOL_ResourceSwing / bars/resource | None / KHQOLResourceSwingDB / None |
| threat | KHQOL_Threat / alerts/threat | True / None / None |
| tooltip | KHQOL_Tooltip / interface/tooltip | True / None / None |
| weaponGuide | KHQOL_Tooltip / / | None / None / None |
| unitFrames | KHQOL_UnitFrames / unitFrames/units | True / None / None |
| partyFrames | KHQOL_UnitFrames / partyFrames/common | True / None / None |

계정 콘텐츠의 구체 경로: KHQOLDB.globalData.npcAlert.entries, globalData.procAlert.classes, globalData.protectedBagItems, globalData.characterProfessions. 이들은 전체 프로필 capture의 common/modules 경로와 분리된다. 전문기술 캐릭터별 레코드는 계정 공용 테이블 안에서 캐릭터 키로 구분하며 사용자 이름을 이번 검증에 수집하지 않는다.
