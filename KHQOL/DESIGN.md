# 사각형 미니맵 Quest Blob Ring 계약

사용자가 수동 SetQuestBlobRingAlpha(0)으로 남던 원형 링이 사라짐을 확인했다. 사각형 외형 소유 중에만 같은 setter로0을 적용하며 ROUND/외형OFF/충돌·편집모드 양도는 자기 변경을 복원한다. 퀘스트 blob 안/밖 알파·추적 필터·아이콘·task/archaeology blob 설정은 바꾸지 않는다.

공개 Forever MinimapFrame API에는 SetQuestBlobRingAlpha와 AllowedWhenUntainted가 있고 대응 getter는 없다. 기존 journal의 실제 getter인 것처럼 가장하지 않는다. 별도 메모리 상태로 로드 후 setter의 공개0~1 쓰기를 관측하고 가장 최근 외부 값을 복원 기준으로 기억한다. 관측이력 없음은 명시적인 가시값1 fallback이며 원래 알파의 실측값이 아니다. 외부 쓰기 뒤 소유권을 내리고 사각형 활성 때 기존 coalesced Request로 재적용한다. 외부 쓰기 후 아직 다시 적용하지 않은 채 OFF이면 그 외부 값을 보존한다. 명시적 외부0도 보존한다. secret/오류/접근 불가면 임의 값 비교·복원을 하지 않는다. 초기 로드 전 외부 설정과 후크 내부의 중첩 외부 변경은 getter 부재로 완전한 검증이 불가능하다.

자기 setter는 pcall과 재진입 카운터를 사용한다. 동일 사각형 재적용에 반복 쓰지 않으며 새 ticker/OnUpdate/이벤트/전역 SavedVariables/통계를 추가하지 않는다. 기존 Map 전투 보류·충돌/마스크 소유권·복원 경로를 따른다. 링 API의 누락/실패는 다른 지도 외형을 끄지 않는다. 실제 렌더링·성능은 별도 인게임 검증 사항이다.

# 프리셋 정확한 탐색·줄별 전송 순서 계약

아이콘 우클릭은 실제 페이지 generalSections에서 extraSettings 소유자가 현재 프리셋 패널인 구역만 펼친다. 단일 옵션 구역도 focusFoldable로 접을 수 있게 하고, 정확한 기존 row.name.settingsItemID로 기존 Navigation.Open을 호출한다. 다른 페이지/게임 설정/선택 패키지 사용 상태는 변경하지 않는다.

기존 줄별 출력 형식을 유지한다. 다중 줄/청크는 첫 줄을 클릭 스택에서 요청하고, CHAT_MSG_PARTY(_LEADER)/RAID(_LEADER)/GUILD의 공개 본문·플레이어GUID·lineID가 일치한 자기 수신 확인 뒤 다음 줄을0.05초 후 요청한다. 단순 지연으로 여러 요청을 겹쳐 보내거나 줄을 합치지 않는다. 자기 수신 확인은 다른 수신자 전원의 성공 확인을 뜻하지 않는다. 공개정보가 없으면 추정하지 않는다. 중복 lineID는 무시하며, 수신 미확인·본문 변형/secret·제한·오류는 최대4초 뒤 남은 줄을 중단한다. 한 줄 출력은 기존 즉시 요청 경로를 유지한다.

출력 중복 클릭을 막고 매 후속 요청에서 소유자/세대/저장 본문/채널/말머리/사용 권한을 확인한다. 편집·삭제·설정/프로필 변경·그룹 변경·세계 이탈 시 자기 배치만 정리한다. 길드 가입 변경과 ADDON_ACTION_BLOCKED/FORBIDDEN의 동기 SendChatMessage 차단도 처리한다. 일시적인 명시적 요청의 확인 프레임1개를 재사용하고 활성 동안만 이벤트와 최대2개의 단발 타이머(수신대기/다음요청)를 소유한다. 완료/실패/취소 뒤 이벤트를 해제하고 이전 콜백은 배치 동일성으로 무효화한다. 기본 채팅/다른 메시지를 지연·정렬·삭제하는 필터는 추가하지 않는다.

HasRestrictions와 ChatMessagingLockdown/secret 표기는 현재 공개 Forever API 정의로 확인했으며 하드웨어 문맥과 지연 길드 전송의 무오류를 보장하지 않는다. 제한 시 전투 종료 후 발송하는 대기열을 만들지 않는다. 수신 실패한 줄의 자동 재전송도 없다. 신원/본문/lineID는 세션 중 해당 출력 확인 메모리로만 쓰며 새 저장/외부 전송/통계 페이로드를 만들지 않는다. 기존 feature.party.chat_request만 실제 네이티브 요청에 사용한다.

아래 ‘모든 줄을 클릭 스택에서 보냄’ 기록은 이번 순서 보완 전 계약이다.

# 프리셋 입력 커서·툴팁 표시 계약

프리셋 이름과 본문은 OnCursorChanged의 공개 x/y/height를 사용해 해당 EditBox OVERLAY에 폭2의 흰색 삽입 커서를 표시한다. y는 native local 좌표 그대로 사용한다. 별도 글자 폭 추정·커서 이동·문자열 재작성·선택 변경·키 입력 가로채기·Ticker/OnUpdate는 추가하지 않는다. 포커스 획득/유실·숨김에서 표시를 정리하고 숫자 비공개/미확인 좌표는 숨긴다. 본문 스크롤은 공개 커서 좌표와 실제 자기 프레임 높이로 뷰포트 범위 안에 제한한다. 실제 Forever 좌표/IME·마우스 선택은 인게임 확인 대상이다.

프리셋 설정 패널의 khqolSuppressTooltip은 메모리 UI 표식이다. 공통 AttachTooltip은 control의 조상에서 이 표식이 있으면 enter 표시만 생략한다. 기존 클릭 가능한 체크박스 라벨 영역/스크립트·메타데이터/진단 바인딩·다른 패널의 툴팁은 유지한다. 필수 사용 안내는 기존 설명문/오류 안내로 제공한다.

아이콘 바는 하단 이름/추가 캡션 FontString을 생성하지 않으며 가로·세로 간격6에 크기만 계산한다. 프리셋 툴팁은 ‘좌클릭 : 메세지 전송’과 ‘우클릭 : 프리셋 편집’, 추가는 ‘프리셋 추가’와 ‘클릭 시, 이동’의 두 줄만 사용한다. 저장 이름/채널/위치/미리보기 안내를 툴팁에 덧붙이지 않는다. 기존 미리보기 전송 차단·드래그·우클릭 경로와 설정/저장/진단 ID는 유지한다.

# 프리셋 길드 채널·미리보기 계약

rollRules.entries[].channel은 기존 PARTY/RAID 외 GUILD를 허용한다. 저장 한도와 ID는 유지한다. rollRules.bar.outsideGroup은 누락에만 false를 보충하는 캐릭터별 설정이다. ON은 그룹·리더 여부와 무관하게 아이콘 바를 표시하지만 PARTY/RAID 전송의 기존 홈 그룹/리더 권한은 완화하지 않는다. GUILD는 공개 IsInGuild=true만 허용하며 OFF 상태에서는 기존 파티·공격대에서만 사용한다. ON 상태의 GUILD 전송은 무관한 그룹 명단 조회 실패로 막지 않는다. 각 줄 직전에 멤버십과 소유자를 재확인한다.

잠금 OFF이고 해당 설정 구역이 보이는 동안은 미리보기이다. 정상 표시 가능한 그룹 상태에서도 미리보기 아이콘 좌클릭은 전송하지 않는다. 위치 드래그/우클릭 설정/[+] 편집만 허용한다. 구역 숨김·잠금·프로필 변경·세계 이탈·위치 편집 중에는 기존 소유자/표시 수명과 충돌하지 않게 정리한다. 새 이벤트·Ticker·OnUpdate·예약은 없다. UI OnShow/OnHide에서 기존 RefreshBar를 호출한다.

임시 이름 키는 new-1~new-5로 행별 분리한다. 기존 저장 ID/진단 ID는 유지하며 저장된 이름이 편집란에 반영된다. 외곽 테두리/행 구분선과 빈 상태 문구는 UI 표시만이며 저장·전송·사용 성공으로 집계하지 않는다. 새 밖에서도 표시 체크박스의 정적 진단 ID만 기존 UsageDiagnostics에 추가한다. 길드명/본문/프리셋명은 수집하지 않는다.

기존 계약 기록(아래의 PARTY/RAID 및 리더 조건은 길드 추가 이전 범위):

# 파티 굴림 규칙 저장·출력 계약

기존 globalData.profileCharacters[profileCharacter].chatAutomation.rollRules 저장소와 rule-N 식별자를 유지한다. 신규 channel은 누락 시 PARTY로 읽고 저장 시 PARTY/RAID를 명시한다. 기존 instant/selected/nextID와 제한 초과 데이터를 일괄 덮어쓰지 않는다. 새 저장은 이름 5자/본문 전체 줄바꿈 포함 250자/빈 줄 제외 10줄/최대 5개를 적용한다.

아이콘 바 설정은 같은 rollRules.bar의 size/locked/layout/position에 캐릭터별로 저장한다. layout은 horizontal(기본)/vertical이며 기존 명시적 locked=false를 보존한다. 미설치 Convenience에는 런타임/검색/설정을 추가하지 않는다. UI 초안은 메모리만 사용하고 숨김·캐릭터/프로필 변경 때 폐기한다. 영구 저장은 저장 버튼, 출력은 저장한 값만 사용한다.

출력은 현재 홈 그룹 및 파티장/공격대장 권한을 확인하고 매 줄 같은 소유자/프로필 세대를 재확인하는 명시적 클릭 요청이다. 일반 UTF-8 본문은 말머리를 제외한 255바이트 예산으로 미리 분할하고 긴 링크/색상 문법은 절단하지 않고 전송 전 거부한다. 모든 요청은 클릭 스택에서 기존 SendGroupMessage를 호출한다. 전투 종료 예약·대화 입력창 주입·성공 추정은 없다. 중간 오류는 이후 요청만 중단하며 이미 보낸 메시지를 되돌리지 않는다.

탐색·추가 편집·매번의 표시 갱신은 사용 성공으로 집계하지 않는다. 메시지 전송 요청은 기존 feature.party.chat_request만 사용하고 본문/프리셋명/채널값을 통계 ID나 페이로드로 전송하지 않는다. 위치·크기·배열·잠금은 기존 PositionStore/PositionEditor/UsageDiagnostics 경로를 사용한다. 이벤트 프레임 1개에 그룹/리더/월드 이벤트 6종, 아이콘 버튼 6개를 재사용하고 새 OnUpdate/Ticker/예약을 만들지 않는다.

# 1.12.1.0 R9 — 포에버 지역·서버 유형 기준

RegionalUniqueNamesEnabled=true인 클라이언트에서는 UnitFullName/UnitName의 두 번째 값이 성이다. GetRealmName 실패 시 성을 서버로 사용하는 fallback을 제거한다. 공개 지역과 C_GameRules의 Hardcore/RP/PvP 규칙으로 논리 서버 범위를 구성한다. 필요한 값이 비공개/누락이면 임의의 기본 서버로 합치지 않는다.

확인된 신규 기록에는 realmSchema=2 및 region/serverType을 저장한다. 과거 기록은 해당 캐릭터 접속 시 GUID로 연결해 갱신하고 원래 realm은 legacyRealm에 보존한다. 미확인 과거 기록은 다른 서버로 단정하지 않고 재확인 대기 수로 표시한다. 기본 프로필 키/설정은 변경하지 않는다. R8 금액 0 보호와 전체 진영 합산을 유지한다.

# 1.12.1.0 R8 — 종료 중 소지금 0 덮어쓰기 차단

PLAYER_LOGIN부터 PLAYER_ENTERING_WORLD까지, PLAYER_LEAVING_WORLD 및 PLAYER_LOGOUT 이후에는 소지금 기록을 중지한다. 종료 이벤트에서 GetMoney를 다시 읽지 않으며 대기 중 재시도와 늦은 이벤트도 쓰지 않는다. 다음 월드 진입에서 재개한다.

이전 양수 기록이 있으면 일반 조회의 0은 보류하고 마지막 기록을 유지한다. PLAYER_MONEY 이벤트로 확인된 실제 0은 저장한다. 이름 fallback에서 공개 GUID로 전환하는 경우에도 같은 보호 규칙을 적용한다. R7의 전체 서버/진영 합산·별칭 중복 방지·공개 이름 기반 식별은 유지한다.

# 1.12.1.0 R7 — 서버 소지금과 안내 설정 배치

서버 소지금은 GUID가 비공개여도 공개 이름+서버로 식별하고, 같은 서버의 모든 진영 기록을 합산한다. 기존 GUID의 유일한 이름/서버 매치만 재사용하며 서로 다른 GUID 기록은 자동 병합하지 않는다. 이름 fallback→공개 GUID 전환은 기존 fallback 기록을 별칭으로 보존하고 중복 합산을 막는다. 서버 공백/대소문자 표기 차이만 정규화하며 다른 서버는 제외한다.

기록은 계정 공용 globalData.characterMoney에 유지하고 프로필 복사/전환으로 이동시키지 않는다. 실패한 금액을 0으로 저장하지 않으며, 로그인 데이터 지연만 최대 3회 재시도한다. 진단 명령은 실제 신원·금액 대신 상태와 기록 개수를 출력한다.

보류했던 근접 안내 배치를 문구/색상 → 글자크기/위치기준 → X/Y로 적용하고 기존 설정 ID/값/동작을 유지한다. 공유 UI 빌더는 변경하지 않는다.

# 1.12.1.0 R6 — 안내 문구와 별도 글자 크기

근접 안내는 중괄호를 덧붙이지 않고 저장 문구만 표시한다. meleeHintSize=0은 기존 거리 글자 크기 상속을 보존하고, UI에서 12~60px를 지정하면 안내만 해당 크기를 사용한다. 기존 미리보기/전투 조건/위치/색상은 유지한다.

# 1.12.1.0 R5 — 설정 미리보기와 전투 중 근접 안내

실전 근접 안내는 UnitAffectingCombat(player)의 공개 true가 확인될 때만 기본공격 거리 판정을 조회한다. 설정 미리보기는 저장하지 않는 owner/db/profile 티켓으로 관리하고 비전투·대상 없음·안내 OFF에서도 스타일을 확인할 수 있게 한다. 해당 설정이 숨겨지거나 프로필/표시 모드/모듈 상태가 바뀌면 종료한다. 재진입 시 자동 재개하지 않는다.

대상이 없는 미리보기는 거리 숫자를 만들지 않고 안내만 표시한다. 기존 업데이트 콜백을 미리보기 동안만 재사용하고 종료 후 대상/마우스오버/테스트가 없으면 분리한다. 타이머·보호 후크·공격 행동을 새로 추가하지 않는다. 설정 패널의 OnHide 스크립트로 미리보기를 정리한다.

# 1.12.1.0 R4 — 근접 안내 위치와 색상

근접 안내는 거리 숫자와 별도 FontString으로 출력한다. 거리 프레임 또는 UIParent 중앙을 기준으로 X/Y를 설정하고 독립 색상을 사용한다. 기본은 거리 프레임 기준 (0,-36), 색상 (1,.3,.2,1)이다. 부모 가시성과 명시적 숨김을 함께 사용하며, 대상 없음/모드 전환/OFF에서 잔상이 남지 않도록 한다. 기존 거리 갱신을 재사용하고 새 타이머/후크/행동은 추가하지 않는다. 위치·색상은 기존 거리 설정과 같은 프로필 범위에 저장한다.

# 1.12.1.0 R3 — 등록 스킬 혼합 거리와 근접 안내

자동 거리 모드에서 선택된 원거리 기준 주문의 공개 사거리 안/밖을 거리 추정 범위와 교차한다. IsSpellUsable/시전 실패는 사용하지 않는다. 최소 사거리 실패는 독립 범위로 너무 가까운 쪽을 배제할 때만 최대 범위 밖으로 좁힌다. 충돌은 unknown, nil은 기존 범위를 유지한다.

Hybrid.lua가 공개 minRange/maxRange와 현재 학습 주문을 읽고 특성/주문/장비/형상/전문화 이벤트에서 캐시를 무효화한다. 이벤트 직후와 0.2초 뒤 재확인하며 비활성/이전 프로필 콜백은 실행하지 않는다. 등록된 원거리 스킬은 일반 스킬 후보 목록에 없어도 혼합 판정에 사용한다.

원거리 최대 경계 및 그 수동값과 동일한 사용자 구간 끝점만 런타임에서 같은 값으로 재매핑한다. 저장된 수동 기준과 색상을 덮어쓰지 않는다. 최대가 원거리 최소보다 짧아지면 경계 자동 적용은 보류한다. 정확한 거리 모드는 유지한다.

근접 기본공격 안내는 기본 OFF. Attack(6603)의 확인된 action/스킬 사거리 밖에서만 {붙어}를 표시하며 원거리 자동공격이나 직업 능력으로 대체하지 않는다. 토템은 HOLD이며 이번 변경에 포함되지 않는다.

## 1.12.1.0 Revision 2 사용자 피드백 반영

이 절이 아래 Revision 1의 거리·파티 출력 정책을 대체한다. 거리의 게임 숫자를 미터로 취급하며 야드/SI 환산과 소수 표시를 제거한다. distance.unitModel=1은 숫자 보존 이관 완료 표식이다. Range:MigrateMetreSettings는 기본값 병합 전에 기존 라이브 DB와 프로필의 실제 저장 필드만 이관한다. 이전 화면의 경계 숫자를 유지하고 반복 이관하지 않는다. 고정 표시는 기본/활성 사용자 구간 경계를 쓰며 걸친 추정에는 닿는 구간 전체의 포괄 범위를 쓴다.

소지금은 GUID·서버·진영별 실패 사유를 분리하고 공개 서버 대체 조회 및 이미 확인한 세션 식별만 재사용한다. 실제 인게임 실패 항목은 진단 전 미확정이다. /khqolmoneydiag는 값 없이 상태만 기록한다.

파티 문구는 기존 rollRules에 줄바꿈을 보존한다. 여러 줄 EditBox는 공통 입력의 프로필/취소 수명을 재사용하되 Enter는 줄바꿈이고 저장은 명시적 버튼이다. 즉시 전송 ON에서 줄별 PARTY 요청을 동일 클릭 안에서 순차 실행하고 첫 제한/오류에 중단한다. 반복 타이머·자동 재시도·다른 채널 대체는 없다. OFF는 클릭마다 다음 한 줄 초안이다. 255바이트/줄, 최대 10줄이다.

아래 기록은 이전 설계 이력이며 충돌 시 이 Revision 2 정책을 따른다.

## 1.12.1.0 기본값과 소지금 및 표시 편의 개선

최고 판매가 표시는 Profiles.installDefaults의 신규 설치·명시적 새 기본 프로필 레시피에서만 ON이다. GeneralConvenience.defaults의 기존 false와 누락값 정책은 유지한다.

MoneyRecords는 계정 공용 globalData.characterMoney의 GUID별 기존 범위를 유지한다. 초기 코어 DB 준비 뒤·이름 갱신·로그아웃·툴팁 진입의 기록 기회를 보완한다. 조회 실패를 0으로 저장하지 않으며 현재 조회 실패 시 같은 식별의 마지막 정상 기록 사용을 안내한다. 현재 GUID를 중복 합산하지 않고 다른 서버·진영 기록을 보존한다. 서버명 정규화나 이름 기반 병합은 추가하지 않는다.

Range distance.fixedBuckets는 기본 OFF이며 대상 거리/auto/range에서만 적용한다. 실제 구간은 metres 기준 [0,5], (5,25], (25,30]이고 내부 yards로 비교한다. 정확값 또는 전체 추정 범위가 한 구간에 포함될 때만 표시한다. yd 전환은 같은 실제 구간의 라벨만 소수 둘째 자리로 환산한다. 원래 결과·색상·공격 판정·마우스오버와 구간 밖 표시는 유지한다.

ChatAutomation.partyRules는 별도 등록 모듈이 아니다. 기존 캐릭터별 chatAutomation 저장소의 rollRules에 안정 ID·선택·문구·instant(false)를 둔다. 내용은 프로필 복사/초기화/전송과 별개이며 사용자 저장 클릭에서만 수정한다. PARTY 초안이 기본이고 출력 버튼에서만 송신을 요청한다. 입력 중인 빈 IME 편집기·기존 초안을 덮어쓰지 않고 API 오류 후 재전송하지 않는다. 기존 party.chat_request와 party.draft 계측 의미를 재사용한다.

Buff Reminder thresholdSeconds의 기존 값·범위·상태 엔진을 유지하며 새 UI 변경 범위는 5~30초다. 침낭 만료 안내는 여전히 실제 429959의 공개 만료 120초 전이다. 보유 확인 시 아이콘을 함께 표시한다. 211527 재고 읽기 실패와 가방 준비 전 0은 미확인이다. 확정 미소지에서 침낭 관련 아이콘만 숨긴다.

1331671 휴식의 확인된 MISSING→ACTIVE 전이에만 세션을 시작한다. 그 시점에 429959 보유가 확인되면 60초 1회, 미보유가 확인되면 60초 3회를 같은 UI에서 예상 진행으로 표시한다. 중첩 증가·중복 오라 갱신은 재시작/단축하지 않는다. 시간 경과는 실제 획득 성공이 아니다. 이동·사망·효과 제거·지역 진입·OFF·프로필 전환은 중단하며 기존 휴식이 있는 로그인/리로드에서 복원하지 않는다. UNKNOWN은 미보유/새 획득으로 바꾸지 않는다. 기존 공유 최소 기한 스케줄러만 사용한다.

기본 토템바 우클릭 확장은 HOLD다. Build 71139 원문에 destroytotem secure 동작과 동적 slotButton 매핑, 기존 활성 토템 아이콘의 우클릭 경로가 존재하지만 실제 전투·이중 동작·적용/복원의 검증 전에는 배포본에 새 실행 경로·설정을 추가하지 않는다. 기존 기본 UI와 유닛프레임은 유지한다.

코어·Convenience·Range의 버전만 1.12.1.0으로 올리고 변경하지 않은 기능 패키지·DevTools 0.4.0·진단 카탈로그는 유지한다. 아래 설계 기록은 보존한다.

## 1.12.0.11 채팅 허용 판정·대체 알림·누락 기본값

PreSend는 공개 InChatMessagingLockdown=false를 필수로 하고 전투 상태 읽기/금지 프레임을 검사한다. 전투 중 IsProtected가 false로 확인된 입력창만 기존 가공을 허용한다. 제한/비공개/실패 상태에서 원문과 기본 전송의 소유권을 유지하며 전송 API 교체·예외 재시도·예약 재전송은 없다. 기존 callback 등록과 진단/사용자 문구 저장 계약은 유지한다.

BuffReminder/Core.lua의 local alternativeGroups/alternativesByClass는 접속 직업과 정적 Spell ID를 연결한다. 활성 등록이 있는 그룹만 기존 한 batch의 관찰 ID를 확장하며 저장 행을 추가/활성화하지 않는다. MAGE 7302/6117의 기존 의미를 보존하고 PALADIN 19 ID를 ANY-OF 누락 억제 정책으로 추가했다. 이는 게임 중첩 모델이 아니며 실제 ACTIVE/MISSING/UNKNOWN이나 EXPIRING을 덮어쓰지 않는다. 같은 직업의 모든 버프/무기·토템을 하나로 묶지 않는다. 다른 직업 조사/보류는 배포의 BUFF-GROUP-RESEARCH.md에 있다.

음식의 기존 FBR InitializeDatabase defaults와 공유 professionProfileDefaults의 세 값만 바꿨다. 기존 MergeDefaults 정책/프로필 레시피/참조 유지/전송 schema 생성 경로를 그대로 사용해 nil만 새 기본값으로 채우고 유효 false/MANUAL은 보존한다. 부모 모듈 사용/계정 등록 목록/캐릭터 데이터는 바꾸지 않는다. 새 설치·누락값의 의도한 동작 변경과 기존 사용자 값 보존을 별도 fixture로 검증한다. 스키마·포맷·TOC 수명·진단 카탈로그 변경은 없다.

## 1.12.0.10 대표 기능 검색과 상세 탐색 분리

SettingsSearchEntries.lua는 기존 논리 control ID를 대상으로 하는 feature, 실제 모듈 관리 ON/OFF의 usage, 순수 화면 바로가기 screen을 N.searchEntryRoles에 명시한다. 문자열 금칙 목록/상위 경로 추측으로 역할을 판정하지 않는다. Register는 기존 ID와 표시명 변환을 유지해 역할을 연결하고 Search는 이 역할이 있는 항목에만 .9의 최종 표시명 일치를 적용한다. 전체 path/범위/상태는 결과 표현용이다.

화면 진입은 search.screen.<screen ID>, 실험실 진입은 search.lab.<기존 module key>인 순수 탐색 ID다. 새 module/사용 상태/저장 모델/진단 카탈로그 항목이 아니다. 기존 상세 control은 검색 대상에서만 빠지며 ID/Attach/논리 경로/직접 Open/위치 편집/진단을 유지한다. 같은 제목의 다른 ID를 합치지 않는다. 실제 메뉴 이름/사용 토글/기능은 추가하지 않는다.

TOC는 SettingsText.lua 뒤에 helper를 로드한다. FinalizeInstallation은 BuildScreens와 설치/prune 완료 후 최초 UI 생성 전에 BuildFeatureSearch를 한 번 실행한다. 설치된 화면/owner만 seed하며 재호출은 멱등이다. 모든 설정 builder를 런타임에서 선생성하지 않는다. 화면 생성 Attach는 동일 ID를 보강하며 최초/생성 후 검색 집합이 같다. 관리의 이동 전용 중복 행은 UI에 남기고 검색에서 제외한다.

Open은 기존 정확한 screen/section·펼침/강조/세대 검증을 유지한다. 순수 화면 진입은 상단으로 이동한다. 기존 버튼/체크박스의 클릭 callback을 실행하지 않으며 시간 도구/프로필도 설정으로만 이동한다. 기능 사용 관리 결과에 종류를 명시한다. 새 게임 이벤트/타이머/폴링/DB나 공개 API 변경은 없다.

## 1.12.0.9 검색 판정과 탐색 표현 분리

SettingsNavigation:Register는 logicalTitle/ID/route/소유자/진단 정체성을 그대로 유지하고, DisplayRouteText 후의 item.title에서 searchName을 만든다. searchTitle은 이 캐시의 원본 표시 제목이다. 최초/설치 정리/Attach/builder 도움말 재등록에서 같은 항목을 갱신하며 Search도 title의 직접 변경을 감지한다. path를 구분자로 분해하거나 값 표시 control:GetText/getter를 검색 이름으로 사용하지 않는다.

Search는 정규화된 쿼리의 모든 단어를 같은 searchName에 plain find로 적용한다. 이름 없음/빈 쿼리는 결과 없음이다. 설명·baseAliases/aliases·호환 words는 다른 소비자용 메타데이터로 보존하되 일치 근거로 쓰지 않는다. 기존 경로 정렬과 중복 제목의 고유 ID는 유지한다. 전체 path와 Scope/Status는 결과 표현에만 사용한다. BuildSearch는 공백 입력을 숨기고 도움말을 새 규칙으로 안내한다. Open/취소/세대 검증/펼치기/스크롤/강조 소유권은 바꾸지 않는다. 게임 기능/모듈/저장/타이머 계약 변경은 없다.

## 1.12.0.8 마법사 갑옷 대체 판정 보완

BuffReminder/Core.lua의 local mageArmorAlternatives는 사용자 지정 7302/6117만 서로 연결한다. 접속 직업이 MAGE이며 두 주문 중 하나를 감시할 때만 같은 기존 AuraReader batch에 두 ID를 포함한다. 등록 DB에 추가하거나 enabled/displayMode를 바꾸지 않는다. 개별 GetBuffState/RecordBuffState는 원래 관측값을 기록하고, 상대가 확정 ACTIVE일 때 MISSING 표시만 제외한다. 활성 갑옷 EXPIRING과 기존 deadline은 유지한다. UNKNOWN을 ACTIVE/MISSING으로 변환하거나 다른 API로 재조회하지 않는다. 클래스 선택 UI는 접속 직업의 판정을 바꾸지 않는다. 직업별 목록은 계정 공용이며 프로필 전환으로 목록을 이관/복원하지 않는다. 새 이벤트/폴링/옵션/파일/로드 연결은 없다.

## 1.12.0.8 수정 계약

| 영역 | 책임과 보존 계약 |
| --- | --- |
| GatheringHighlight:Classify/Tick | 일반 상호작용 커서 + 공개 GameObject ID/판정 + 비퀘스트 + 상자 명칭을 함께 확인한다. 새 명칭 판정을 전리품 출처 증명으로 저장하지 않는다. 미확인 캐시만 기존 0.2초 틱에서 재확인하며 확정 분류/반짝임 캐시는 유지한다. |
| Todo:IsTodoWindowLocked/SetTodoWindowLocked | 기존 clock.db.todo.window.positionLocked와 PositionStore를 사용한다. 실질 변경에 한 번 저장하고 잠금 중 드래그를 중단한다. 새 저장 키·모듈·잠금 범위를 만들지 않는다. |
| Todo 창의 lockButton | 설정 행 대신 노트 창 상단에 표시한다. 프로필 재적용 시 아이콘/현재 getter를 갱신한다. 설정 페이지 검색 항목은 제거하지만 기존 setting.todo.control013 바인딩/클릭 집계를 재사용한다. |
| PositionTargets/PositionAnchors | note 대상 ID와 노트 자체 좌표는 유지한다. quest HUD 대상 ID는 questNavigator 소유이며 todo 설정/위치 편집에는 합치지 않는다. QuestNavigator 미설치 시 HUD 편집 진입을 만들지 않고 노트의 공유 길 안내 실행은 유지한다. |
| CastBar:SetTargetDrawLayers | 원본 alpha 애니메이션은 SetAlpha hook을 우회한다. 원본 draw layer 다섯 개의 공개 boolean만 읽어 저장하고 표시 대체 중만 가린다. 위치/스크립트/원본 애니메이션을 교체하지 않는다. |
| CastBar 복원/실패 | 원래 false였던 레이어 및 이후 네이티브/타 애드온의 공개 변경을 복원한다. 실패 기록은 성공 전 지우지 않는다. 미지원/읽기 불가/거부/무효 쓰기는 사용자 원본 표시로 복귀하거나 적용 보류한다. 새 상시 갱신은 없다. |
| PartyButton/ChatAutomation | 클릭에서만 SAY 또는 참여/초대를 요청한다. 공개 우호 플레이어·홈 그룹 상태·전체 이름을 확인한다. 수동 인사는 중복 판정만 우회하되 기록은 남겨 예약된 자동 인사 중복을 막는다. 자동 인사 ON인 파티장은 우호 대상 초대/대상 없으면 인사이며 OFF의 초대 정책은 유지한다. |
| ChatEnhancement:SubmitPartyJoinRequest | 기본 메뉴와 같은 C_PartyInfo.RequestInviteFromUnit(fullName)을 한 번 호출한다. 기존 2초 초대 속도 제한을 공유하고 거부 후 다른 API/자동 귓속말로 재시도하지 않는다. 응답을 서버 가입 성공으로 해석하지 않는다. |

대상 시전바의 기존 차단 표시 0.65초와 원본 종료 흐름은 유지한다. 취소 불가능한 콜백은 기존 ticket에 프로필 세대/현재 활성 검사를 함께 사용한다. 설치·프로필·전송·메뉴·모듈 ON/OFF·초기화 소유권은 변경하지 않는다. 아래 1.12.0.7 및 이전 기록은 각 버전의 계약/이력이다.

## 1.12.0.7 표시 페이지와 논리 경로

SetPageScrollLayout에는 현재 표시 카테고리(settings.page)를 전달합니다. UnitFrameDetails의 unit/part/category 선택과 CastBar의 castUnit 선택은 기존 논리 route를 유지하고 레이아웃만 현재 페이지에 맞춥니다. 옛 unitFrames/bars를 레이아웃 키로 전달하면 신규 6개 카테고리의 헤더 공간이 빠지므로 사용하지 않습니다.

검색 동의어는 SettingsScreens의 화면 메타데이터에서 제공하며 Navigation:Register가 기존 항목 ID에 결합합니다. 새 모듈·저장 키·진단 번호·검색 결과 항목을 만들지 않습니다. 공유본은 동일 Full 파일에서 UnitFrames와 DevTools 패키지만 제외합니다. 코어 Diagnostics와 두 카탈로그의 독립 배포 계약은 유지합니다.

기존 환경 타이머/모닥불 빌더는 정적 SearchIndex가 없어 첫 방문 전 검색에서 빠졌습니다. SettingsScreens에서 각각 기존 HUD 바 두께/글자 크기의 동일 route·section·title ID를 미리 등록하고, 본문 Attach가 같은 항목을 재사용합니다. 추가 검색 결과 ID나 가짜 설정/모듈을 만들지 않습니다.

Navigation:Open은 ShowPage의 선택적 navigationRefresh 인자로 기본 페이지의 중복 paint를 건너뛰고, 세부 선택 후 동기 갱신 및 serial/프로필 세대/현재 화면/표시 상태를 확인하는 기존 focus pass를 유지합니다. 직접 ShowPage/ShowSettings 호출은 종전 두 표시 pass를 유지합니다. UI:Refresh가 이미 수행하는 배치 계산을 Presenter/RefreshActivePage에서 앞서 반복하지 않습니다. 설정 본문 생성/캐시 수명은 변경하지 않습니다. 침낭 만료 알림은 고정 표시 문자열 한 곳만 변경하며 사용자 입력 문구를 재저장하지 않습니다.

## 1.12.0.6 추가 계약

SleepingBag.Update/Render에 최대 중첩 갱신 상태를 추가한다. 600초 이하의 공개 만료 시각과 관측한 휴식 진입(또는 실제 60초 구간 시각)만 사용한다. refresh 상태는 기존 세션 객체에만 두고 실제 버프 만료 연장이 확인되기 전 갱신 완료를 만들지 않는다. 아래 1.12.0.5 책임 분리와 프로필/설정 계약은 그대로 유지한다.

# 현재 유지보수 구조 — 1.12.0.5

코어의 설치 판정(Installation), 등록/자원/보류(ModuleRegistry), 프로필 정책(Profiles), 외부 전송 검증(ProfileTransfer), UI 커밋과 공통 컨트롤(UI.lua)의 책임을 유지합니다. 두 번째 로더나 이벤트 버스는 없습니다.

| 현재 파일 | 책임 | 기존 공개 진입점 |
| --- | --- | --- |
| UI.lua | Theme, 가용성/등록, 갱신·commit, 공통 컨트롤/빌더 | 기존 KHQOL.UI 메서드 |
| UI/SettingsSkin.lua | 글꼴/캡션/페이지 도입/표면/버튼 외형 | Font, CreateLabel, Surface, SkinButton 등 그대로 |
| UI/SettingsInputs.lua | 색상 transaction/입력 초안·취소 | OpenColorPicker, BindInput, CreateEditBox 등 그대로 |
| ProfileValues.lua | snapshot 복사, 라이브 참조 유지 교체, 미래 키 내부 보존 | CopyProfileValue, ReplaceProfileValue, PreserveUnknownProfileValue |
| Profiles.lua | 범위 필터·기본값/이전·capture/load·전환/복원 | 기존 KHQOL 프로필 API |
| KHQOL_Threat/UI/SettingsTab.lua | 기존 위협 설정 builder와 등록 | Threat:BuildSettings 유지 |

TOC는 Installation → ProfileValues → Profiles → ProfileTransfer → UI.lua → SettingsSkin → SettingsInputs → 기존 UI helper 순서를 사용합니다. 새 파일은 함수 정의만 분리하며 별도 프레임·이벤트·타이머·저장 테이블을 만들지 않습니다. 이동한 함수 본문과 남은 코드의 동일성을 전후 비교합니다.

이번 결과의 보존 계약·기준선 오류 B001·검증 범위는 REFACTOR-PLAN/PROGRESS/VALIDATION.md를 기준으로 읽습니다. 신규 기능, 설정/기본값 변경, 폴링 간격 변경, 진단 카탈로그 재발급은 없습니다. 아래 기존 설계 문서는 역사 기록으로 보존하며 현행 구조와 차이가 있을 수 있습니다.

---

# 이전 설계 기록

# 1.11.9.3 갱신·기본 버프 계약

Range ItemEvents는 distanceItems/melee items/요청한 장비ID의 완료만 처리한다. 무관한 전역 이벤트는 표시/GUI/재배치로 전파하지 않는다. 관련 완료는0.1초 안에 하나로 합쳐 캐시 무효화·표시와 실제 의존 컨트롤만 갱신한다. 프로필 세대와 ticket identity를 확인한다. 새로운 반복 갱신기는 없다.

SpellDetails는 같은 미로딩 numeric ID를 세션 중 중복 요청하지 않는다. 매 조회의 공개 API 결과는 계속 확인하므로 자료가 준비되면 사용한다. BuffReminder는 현재/선택 직업 및 자신이 대기 중인 주문의 알림만 처리한다. Food 재고 완료는 요약/아이콘만 갱신하며 전체 페이지 refresh를 하지 않는다.

classes[token].common의 wellFed/rested는 지원9개 직업 각각 기본true다. 수동 buffs 배열은 보존하고 공통 효과가 켜졌을 때 같은 공개 이름/확인ID의 수동 표시를 중복하지 않는다. 포만감은 실제 공개 오라 이름/효과 관찰을 사용한다. 1249519는 실제 이름이 포만감/Well Fed로 확인된 경우에만 아이콘 후보로 쓰며 보지 못한 주문ID를 실제 효과라고 단정하지 않는다. 실제 관찰한 오라 아이콘을 우선한다. 충분한 휴식/침낭은 사용자가 제공한429959/211527/133662다.

음식과 침낭은 utility band에 배치한다. food.placement와 sleepingBag.placement는 ABOVE/BELOW다. 기본 버프 줄의 실제 범위 밖에 배치하며 기존 네 정렬 방향을 유지한다. 식사 진행은 실제 eating timestamp와 검증 필요 초를 사용하고 기본 포만감 아이콘에 표시한다. 직접 요청/섭취/포만감 계측 의미는 보존한다. 침낭은 별도 음식 요청 지표로 집계하지 않는다. secure item action은 비전투 직접 클릭만 가능하고 전투에서는 기존 action identity/좌표를 유지·가림 처리한다.

휴지통 집중 진입은 자체 commonSections의 펼침 상태만 변경한다. 슬라이더의 자체 FitSlider/AnchorToSlider 계약을 사용하고 현재 값 레이어를 유지한다. 전문기술 notes 저장값/과거 통계 정의는 보존하되 런타임 등록 게이트와 UI 토글은 제거한다. 설정 프리뷰 선택 대신 아이콘 자체의 기술ID를 사용한다. 현재 단계/진영/프로필 ticket과 지도 검증은 같다.

전문화 조회는 기존 INSPECT_READY·GUID 소유권·간격/timeout·수동 살펴보기 버퍼 보호를 유지한다. 공개 GetSpecializationInfo 포인트, 레거시 탭/랭크 및 구조화된 GetTalentInfo, 살펴보기 선택ID/인덱스를 대조한다. 분포를 완전히 읽지 못하면 이름만 사용하고 0값을 특정 전문화로 추측하지 않는다. 검증된 대상 configID 없이 C_Traits의 플레이어 config를 상대 자료로 쓰지 않는다. /khqolspec은 지원 유무·최근 경로만 출력한다.

---

아래는 이전 버전 기록입니다. 현재 사용법은 위 안내를 따릅니다.

# 1.11.9.2 거리·HUD 계약

distance.measurement는 auto(이전값 기본)/exact. exact 선택은 format=single, singleStep=1로 전환한다. UnitDistanceSquared의 checked=true 공개 값 또는 같은 지도 UnitPosition 공개 좌표만 실제 거리로 사용한다. 미지원 exact는 unknown/exact-unavailable이며 item/spell 구간을 정확한1단위로 보간하지 않는다. auto는 기존 item/spell Bounds를 유지한다. 가장 가까운 동종 NPC와 선택 대상의 동일성을 보장할 수 없는 ClosestUnitPosition 등은 사용하지 않는다.

maxMeters 저장 경로를 유지하며 UI 단위별45~80/step5로 정규화한다. 초과가 확인된 원본 값은 상한+와 far색이다. upper만 상한을 넘어서는 걸침 구간은 확정 far로 만들지 않으며 ~상한+로 구분한다. custom colour보다 확인된 cap 초과의 far색을 우선한다. 범위 표시 bucketSize와 단일 표시 singleStep은 독립이다. 옛 custom yd 경계의 소수는 보존하고 UI만 정수, 새 직접 편집은 정수로 제한한다. 기존 거리0.08초 갱신을 유지한다.

HUD.lua는 shieldHUDSide/기본true shieldCombat/hudTextColors를 보충한다. 타이머 identity별 측면/칸을 고정하고 우선순위 정렬로 행이 바뀌면 레이아웃 키를 갱신한다. 같은 측면의 보호막은 별도 외측 칸이며 텍스트도 분리한다. hudTextPositions/colors는 타이머별 프로필 저장값이다. 설정의 편집 대상 선택은 보기 상태이며 통계에 저장하지 않는다. 고정 색상 없음은 기존 상태색을 의미하고 취소는 없음 상태까지 복원한다. 전투 중에는 편집/예시를 중지하고 public 실제 데이터의 HUD만 유지한다.

ReadNamed는 공개 이름 API가 있으면 그 경로로 보호막 계열을 읽고 반환된 실제 랭크 ID와 숫자도 공개/분류를 확인한다. 실패/비공개는 UNKNOWN이며 다른 API로 우회하지 않는다. API 부재 또는 이름 데이터 미로딩만 기존 Read 경로를 사용한다. 전체 흡수 합계와 개별 지속 시간은 기존 의미를 유지하며 비공개 값을 읽거나 캐시된 과거 보호막을 현재값으로 위장하지 않는다. 활성 렌더는 시간만 줄이고 새로운 오라 반복 조회기는 없다.

PositionAnchors에 환경 타이머 headless 항목을 연결하여 설정창을 닫아도 그룹·텍스트 핸들을 유지한다. 좌표 변경은 기존 위치 저장/프로필 세대/전투 취소를 사용한다. 카탈로그10은 이전1,716행과 최대 거리 ID를 보존하고 설정7개만 추가한다. 프로토콜/스키마/기록OFF 의미는 같다.

---

아래는 이전 버전의 기록입니다. 현재 사용법은 위 안내를 따릅니다.

# 1.11.9.1 설계·호환 계약

AuraSnapshot은 Core AuraReader의 공개 값/읽기 가능 정책으로 player HELPFUL 목록을 완전하게 읽은 경우에만 배열을 반환한다. 현대 API의 오류/비공개 값을 레거시 API로 우회하지 않으며 불완전한 결과는 부재가 아니다. 자체 반복 조회기는 없다.

FoodEvidence는 아이템 분류와 공개 tooltip의 비창조/처치 경험치 5%/필요 초를 근거로 후보를 만든다. 4592는 사용자 원본 툴팁 근거다. 다른 고정 ID를 추측해 넣지 않는다. ko/en만 해석하며 미확인 자료는 자동 후보에서 제외한다. 후보·재고를 한 번의 가방 순회로 수집하고 아이템 로딩 요청은 가방 상태당 중복하지 않는다. 포만감/식사 관찰은 오라 이벤트 전까지 캐시한다. 미확인 포만감은 아이콘을 숨긴다. 실제 식사 시작 timestamp와 선택 음식의 검증 초로 시각 진행을 만든다. 직접 요청이 없는 가방 사용/리로드의 공용 식사 오라를 특정 음식 사용 통계로 귀속하지 않는다. 요청·섭취 확인·포만감 확인은 기존 세 단계 ID를 유지한다. 시간 경과만으로 성공을 생성하지 않는다. 마지막 재고 소모 시 실제 진행/귀속을 보존하되 재고 없는 secure item action은 비운다.

Range singleStep은 정확한/추정 단일 값에 사용하며 bucketSize는 범위 표시용이다. 원본 측정은 그대로이며 추정 단일 값에 ~를 유지한다. 현재 측정 상태 표시는 기존 결과를 사용하고 추가 측정하지 않는다. colorRanges[].after는 start/near/dead/ranged/far/neutral 중 하나다. 기존 값이 없으면 neutral로 채워 과거 기본 행 아래 배치를 유지한다. 기본 행끼리의 순서는 고정하고 사용자 행을 삽입한다. 실제 색 판정 우선순위는 기존대로 사용자 행 순서 후 기본 구간이다. 5글자 제한은 새 UI 입력에만 적용하며 과거 이름/원본 yd 값을 읽기만 해도 고쳐 쓰지 않는다. 배열 identity/profile generation/revision의 기존 stale callback 방어와 최대 3개 제한을 유지한다.

UnitFrames markOffsets는 player/target 각각 faction/skull의 x/y를 프로필에 보충한다. native 마크 위치는 기존 Write/Release가 소유하며 badge가 circle을 따를 때 보정을 중복 적용하지 않는다. target custom/native skull은 같은 보정값을 사용한다. 전투 중 geometry 변경을 보류하고 전투 종료 후 최신 상태를 적용한다. 마크 프리뷰는 기존 status 잠금·공통 PositionAnchors writer로 연결하며 전역 편집 시작으로 계측하지 않는다. native 플레이어 해골이 없으면 임의 해골을 만들지 않는다.

ShieldTimers는 환경 타이머의 active/rows/render 경로를 재사용한다. 기본 OFF이며 enabled 동안에만 오라/흡수 이벤트를 등록한다. base spell의 공개 현지화 이름으로 같은 계열의 랭크를 대응한다. 개별 지속 시간은 오라의 duration/expirationTime이며 전체 흡수량은 UnitGetTotalAbsorbs 결과다. 합계를 개별 오라 잔량으로 복제하지 않는다. 값을 읽을 수 없으면 -이며 지속 시간을 읽을 수 없으면 불확실한 타이머를 제거한다. 기존 활성 프레임 갱신기는 시간만 줄이고 오라/흡수 API를 매 프레임 조회하지 않는다. 보호막은 기존 중앙/소리 긴급 경고를 발생시키지 않는다. HUD 텍스트 위치와 새 타이머 필드는 프로필 전송에 보존한다.

catalog9는 기존 1,680개 고정 행을 보존하고 고정 설정 18개만 추가한다. schema1/protocol1, 사용자 입력값·좌표·이름 미수집, DevTools OFF 안전 동작을 유지한다. 실제 1.60.1/70959의 API 공개 범위와 보호 동작은 정적·모의 검사로 보장하지 않는다.

---

아래는 이전 버전의 기록입니다. 현재 사용법과 제한은 위 안내를 따릅니다.

# 1.11.9.0 설계·호환 계약

SettingsUI의 좌측 두 Slider 객체/숫자 입력/공통 commit·cancel·diagnostics 계약을 유지하되 해당 track/thumbnail만 숨기고 정수 normalizer+step5를 준다. 다른 CreateSlider는 변경하지 않는다. general.windowOverlap의 BLIZZARD/KHQOL 의미·프로필 범위는 유지하며 WindowLayers의 기존 모달/책/전투 정책에 연결한다. 실제 구분 근거 없는 3번째 레이어는 추가하지 않는다.

NativeAlerts는 기존 account alerts.recipeScale/position/locked/enabled를 유지한다. 알려진 NewRecipeLearnedAlertSystem/LootAlertSystem/LootUpgradeAlertSystem의 실제 pool/container 계약을 검사한다. active banner별 native base scale×공통 배율을 tracked appearance로 소유하고 부모 scale은 바꾸지 않는다. known pools를 함께 보아 stack head를 판별하며 native queue/filter/scripts를 대체하지 않는다. 접근 실패·전투·편집 모드는 기존 보류/복원 경로다. GroupLootContainer는 별도 계정 좌표/scale이다.

FBR의 파일·TOC·소유자/검색/위치는 Convenience로 이동하나 buffReminder/ForeverBuffReminder/ForeverBuffReminderDB 및 계정 classes[].buffs는 그대로다. Core SpellDetails helper가 FBR와 Labs ProcAlert의 독립 조회를 담당한다. profile 외형 glowType/glowColor/food는 추가 default만 보충한다. Pixel은 plain textures를 재사용하고 active icon에만 updater가 있으며 EXPIRING Alpha 효과와 동시에 돌지 않는다. 외부 Glow library는 배포하지 않는다.

Food는 itemID와 eatingSpell/wellFedSpell을 구분한다. 배포 verified whitelist는 의도적으로 비어 있다. 자동 후보는 versioned source/nonConjured/killXP=5/주문 대응/seconds가 모두 있는 데이터만 허용하며 유효한 현재 후보→ID순으로 선택한다. 수동 음식은 공개 Food&Drink 분류와 가방 재고·잠금·사용 가능을 확인한다. secure action은 OOC에 item:itemID로만 설정한다. 전투 cover·편집 차단을 재사용한다. 요청, 실제 섭취 오라의 시작, 실제 포만감 오라는 별개 계측이다. 후자의 검증 데이터가 없으면 진행/성공을 만들지 않는다. 시간 경과는 성공이 아니다. 공유 식사 오라만 있는 /reload는 선택 음식으로 귀속시키지 않는다. 이벤트는 enabled 상태와 pending generation을 확인하며 가방/오라 상시 scan을 새로 만들지 않는다.

Range는 새 singleStep(1–5)/colorRanges(0–3)/nextColorRangeID를 기존 distance profile 경로에 저장한다. 측정값·구간·사용자 경계는 yd이며 UI 변환은 .9144이다. 사용자 경계는 단위 정규화에서 제외한다. 실제 원 값으로 위쪽 inclusive 일치, 추정은 finite 전체 포함에만 색상을 적용한다. default/deadzone/unknown 판정은 fallback이다. 고정3개 UI slot은 개별 search/getter 문맥을 가지나 데이터 ID는 저장 row.id이고 통계는 동일한 고정 필드 ID다. revision+배열+profile generation으로 stale callback을 거부한다. 동적 배열은 ProfileTransfer에서 별도 검증/복사한다.

대상 해골은 간결한 frame에서만 숫자를 대체한다. native shown이 확정되면 추가 skull은 숨긴다. 숫자 alpha는 독립 decoration owner로 복원하고 PvP/진영 위치는 기존 Write/Release가 소유한다. 비밀 문자열 폭 대신 글꼴3글자 예약폭·공개 아이콘 크기·간격으로 계산한다. 전투 배치는 현재 target 상태로 재평가한다. 새 위치 설정/함수 교체/보호 우회는 없다.

진단 protocol1/schema1은 그대로다. 새로운 설정18개는 정적 alias/definition만 추가했다. 음식 feature3개도 값 없는 고정 ID다. 기존 menu.labs.buff는 새 편의 메뉴 방문을 alias하여 이력을 보존한다. 모의 검증은 실기/taint 검증과 구분한다.

---

# 1.11.8.24 입력·휠·세션 잠금

ParseTodoWaypoint는 X/Y 토큰과 뒤 메모를 분리하고 기존 반환 순서 x,y,label,map,selector를 유지합니다. 공백/쉼표는 좌표 사이에만 처리합니다. 명령의 숫자 지도 우선순위와 노트 내부 /way의 현재 지도 + 숫자 메모 우선순위를 구분합니다. 기존 노트 문자열을 일괄 재작성하지 않습니다. AddTodoCoordinate는 정규화 좌표 API이며 같은 지도·기존 소수점 5자리 백분율·같은 label을 재사용하고 두 번째 반환값 duplicate로 구분합니다. 전문기술은 이 결과에서만 새 항목 완료를 판정합니다.

캐릭터 변수 KHQOLPartyCharDB의 wheelEnabled/up/down을 유지하고 누락된 shiftUp/shiftDown만 0으로 보충합니다. 편집 보조키는 모듈 메모리의 UI 선택입니다. 네 조합은 개별 검증/자식 SecureActionButton을 사용합니다. 하나의 SecureHandlerStateTemplate controller가 기존 RegisterStateDriver로 수정키를 감지해 현재 마우스 진입 버튼의 임시 바인딩만 갱신합니다. Ctrl/Alt 또는 미등록 Shift에는 일반 휠을 대신 걸지 않습니다. 일반 Lua의 전투 중 protected attribute 변경은 기존 RequestApply/Defer 경로로 보류합니다.

clockWindowLocks.tools/timerBar는 SavedVariables 밖의 세션 값입니다. 처음 읽을 때 false이고 숨김/프로필 전환으로 초기화하지 않습니다. 자물쇠는 드래그를 끝내고 기존 SaveClockTool을 호출합니다. 기존 positionLocked/timerBarLocked는 삭제하지 않으며 스톱워치/중앙 알림의 기존 조건과 전역 편집의 기존 잠금 동작에 남깁니다. 창별 아이콘은 기존 toolsLocked/timerBarLocked 설정 변경 ID를 사용하고 Position Editor start를 발생시키지 않습니다.

---

# 1.11.8.23 공통 확장 레벨 정책

정적 rankCatalog.expansionLevels의 [150]=10, [225]=20, [300]=35를 모든 전문기술 rank.maximum에 적용합니다. 사용자 제공 서버 공통 규칙이며 웹에서 새로 검증한 값으로 표시하지 않습니다. levelStatus는 기존 판정 계층이 읽는 VERIFIED, levelSourceType은 USER_CONFIRMED이고 출처/확인일을 기록합니다. 이전 필드 값·상태·출처는 levelReference에 보존합니다. 새 프로필/SavedVariables 키나 반복 조회는 없습니다. 75·미지원 상한·읽기 불가 현재 값에는 임의 수치를 넣지 않습니다.

ShowNoteResult는 기존 동일 노트/핀 티켓으로 길 안내 메뉴 한 개만 생성합니다. note 선택지와 ToggleTodo 분기를 제거했습니다. 이전 후보 선택 메뉴의 두 번째 행은 숨겨집니다. 등록의 원래 조건·안전 제한·중복/메모 정책과 조회/요청/완료 계측은 그대로 사용합니다.

---

# 1.11.8.22 보완 설계

PositionAnchors는 소유 테두리에만 가로 caption을 표시합니다. 내부 sample FontString을 만들지 않습니다. caption은 앵커 폭 대신 자체 글자 폭과 최소 폭으로 배치하고 word wrap을 끕니다. UnitFramePositions의 공통 ‘위치 미리보기’ sample도 제거했습니다.

파티 프레임 프로필 positionLocks.party/raid는 기본 true입니다. 공통 앵커용 PositionTargets focus만 선택한 공격대 배치를 지정하며 기존 전역 편집의 두 target ID와 현재 인원 기반 동작은 유지합니다. writer는 캡처한 계정 프레임 프로필에 쓰고 current predicate가 프로필/선택 변경을 거부합니다. 수동 프로필·배치 전환 전 진행 중인 드래그를 확정하고 자동 역할/인원 변경 시 재검증합니다.

ProfessionGuidePolicy는 조건/후보 완전성/장소 수의 공통 판정을 유지하며 4곳 이상의 일반 교관만 요약합니다. 요약은 등록 대상이 아니고 1~2곳만 기존 Ticket/Register 경로를 사용합니다. 낚시 레벨 보완은 정적 카탈로그에 field source/check date를 붙여 기록합니다. 그 외 자료 미표기는 UNKNOWN이며 0/조건 없음으로 바꾸지 않습니다. 새 조회 타이머나 매 프레임 갱신은 추가하지 않았습니다.

---

# 1.11.8.21 위치 잠금·이동 테두리

PositionLocks는 원래 설정 getter/setter/활성 조건과 통계 ID를 유지한 체크박스를 탭 아래 positionLockHeader에 배치합니다. 모듈 헤더에는 설명과 모듈 사용만 있습니다. 잠금 행 높이는 본문 스크롤과 대상/부품 탭의 가용 높이 계산에 반영합니다.

PositionAnchors는 잠금 OFF인 대상에만 기존 ModuleRegistry PositionTargets를 요청하고, 공개 rect로 KHQOL 소유 프레임을 배치합니다. 이동 종료 시 기존 target.write와 PositionStore.Committed를 사용합니다. 저장된 잠금 OFF는 페이지를 방문하기 전에도 주요 대상별 descriptor로 복원합니다. 프로필 세대·대상 유효성·전투·전역/기본 UI 편집 상태를 검증합니다. 매 프레임 조회나 반복 타이머는 추가하지 않았습니다.

NPC 배너에는 bannerPosition과 locked를 추가했습니다. NativeAlerts는 기존 계정 범위 roll/alerts 저장 구조에 locked만 추가했습니다. 유닛 프레임의 positionLocks와 선택적 simpleAuras는 현재 전체 프로필에 저장합니다. 시계 공유 잠금은 기존 positionLocked와 timerBarLocked를 동시에 기록합니다. 기존 값이 서로 다르면 둘 중 하나가 OFF일 때 통합 상태는 OFF이며, 다음 명시적 조작에서 두 값을 맞춥니다.

버프 감사 알림의 기존 전용 preview·클릭/감사 인사·우클릭 닫기·드래그 경로는 유지하며 공통 프록시로 덮지 않습니다. 보호된 Blizzard UI는 소유 프록시를 이동하고 기존 안전한 위치 적용/복구 계층을 사용합니다. 전문기술 표시 정책·데이터·등록과 공통 슬라이더 구현은 .20과 동일합니다.

---

# 1.11.8.20 전문기술 안내 표시·등록 정책

ProfessionGuidePolicy의 Presentation이 툴팁과 등록의 공통 기준입니다. 기본 숙련과 상한·레벨을 독립적으로 공개 조회하며, 상한으로 배운 단계를 판별합니다. 읽기 불가 기본 숙련을 오래된 캐시로 대체하지 않습니다. 조건은 VERIFIED 임계값, 명시적 NONE, UNKNOWN을 구분하고 UNKNOWN을 0/없음으로 해석하지 않습니다.

ProfessionSites는 기존 정적 단계 카탈로그와 별개로 보존된 WOWF 원문 목록의 구성 서명/수를 기록합니다. 목록·필수 필드·장소 식별 근거가 불완전하면 적은 NPC 수로 희소 장소를 추론하지 않습니다. 등록 가능 좌표 수와 장소 수는 별개입니다. 명시된 마을/습득처나 동일 지도·동일 원문 좌표만 합치고 도시 전체/근접 거리로 합치지 않습니다.

선택 티켓은 실제 표시한 장소의 대표 후보, 현재 진영/상한/다음 단계/프로필 세대/owner를 검증합니다. 레벨·기본 숙련 조건도 선택 시 다시 판정합니다. 기존 AddTodoCoordinate·지도 핀·중복/안내 엔진을 재사용합니다. 정적 데이터와 티켓/캐시는 SavedVariables에 복사하지 않습니다.

---

# 1.11.8.19 위치 잠금 UI 결정

PositionLocks가 공통 고정 헤더 레이아웃을 소유합니다. PositionEntry와 모듈별 선택 메뉴는 제거했습니다. 페이지·탭·유닛·부품에 일치하는 실제 잠금만 직접 표시하며 기능 사용 설정은 본문에 남습니다. 설명 줄바꿈과 잠금 행 수/이름 높이를 본문 시작 위치 계산에 반영합니다.

기존 22개 잠금의 저장값·callback·가용성·범위는 유지합니다. 추가한 버프 알림 잠금만 새 프로필 값이며, 이동 좌표는 기존 buffThanks.position 테이블을 사용합니다. 실제 알림의 원점과 인덱스 오프셋을 분리하여 어느 아이콘을 끌어도 같은 묶음을 이동합니다. 다른 아이콘은 이동 중인 소유 프레임을 기준으로 붙여 OnUpdate를 추가하지 않습니다.

잠금 OFF는 설정 변경입니다. 전역 Position Editor Enter와 구분하며, 클릭/드래그는 같은 마우스 해제를 두 번 해석하지 않습니다. 전역 편집/전용 보호 대상의 안전 정책과 기존 위치/크기/초기화 기능을 보존합니다.

---

# 1.11.8.18 — 상단 잠금·숙련 안내 계약

PositionLocks는 기존 컨트롤 선언을 PositionLock으로 옮깁니다. 저장값을 새로 만들지 않고 원래 route/section/title/getter/setter/predicate를 유지한 Checkbox를 고정 헤더 holder에 생성합니다. 표시 문구만 ‘위치 잠금’으로 통일하며 검색/통계는 원래 제목을 사용합니다. availabilityParent가 원래 소유 패널의 모듈/Labs 조건을 읽습니다. 같은 route/title은 한 컨트롤로 재사용하고 새 패널로 교체된 경우 이전 검색 컨트롤을 정리합니다. Header Refresh는 setter나 Changed를 호출하지 않습니다.

모듈 사용 X와 잠금 X를 일치시키고 복수 이름을 왼쪽에 둡니다. 각 이름 높이·행 간격·설명 줄바꿈·편집 버튼을 합산합니다. 본문 폭 600 미만에서는 설명 아래 조작 영역을 둡니다. 전체 편집기와 기존 좌표/크기/초기화 동작은 유지합니다. 세션 상태 잠금과 프로필 좌표를 구별합니다.

ProfessionRanks는 제공 문서와 WOWF 원문의 사실 데이터입니다. 기존 recipeCatalog와 분리되고 SavedVariables에 저장하지 않습니다. 레벨/숙련/비용의 미표기는 nil+UNKNOWN입니다. 현재 tier는 공개 base rank/maxRank의 maxRank가 알려진 75/150/225/300과 정확히 일치할 때만 확인합니다. 장비/종족/임시 보정은 더하지 않습니다. 다른 상한이나 unreadable/secret 값은 최종 단계로 간주하지 않습니다.

Native RankBar는 BACKGROUND 비입력 템플릿이므로 마우스를 강제로 켜지 않습니다. KHQOL 소유 UIParent 자식 i를 공개 RankBar의 오른쪽에 앵커하고 원래 바를 수정하지 않습니다. 늦은 로드/전환/레벨/숙련 이벤트에 제한된 갱신을 합칩니다. 전투 중 앵커 생성/변경은 미루며 OFF는 이벤트·예약·툴팁·메뉴를 정리합니다. 새 OnUpdate나 전체 기술 목록 폴링은 없습니다.

등록은 현재 기술/상한/다음 tier/owner/profile generation/epoch를 다시 확인합니다. 원문 uiMap 숫자만으로 허용하지 않고 현재 C_Map.GetMapInfo의 ID/이름/Zone·City 종류를 대조한 뒤 0~100 좌표를 한 번 0~1로 바꿉니다. 다른 지역 ID를 추측해 대체하지 않습니다. 기존 AddTodoCoordinate/EachTodoTask와 노트 pin route ticket/StartTodoPinGuidance를 사용합니다. 메모 저장소·안내 엔진을 추가하지 않습니다.

새 기능은 정적 진단 ID만 Emit합니다. NPC/좌표/캐릭터/숙련값/본문을 전달하지 않습니다. 실제 tooltip 표시 구간에만 guide 1회, Refresh 0회입니다. 우클릭 요청과 실제 새 노트 항목 생성, 명시적 안내 true 반환을 구별합니다. 기존 통계 ID·schema·protocol과 슬라이더 입력/정규화 계약은 유지합니다.

---

# 1.11.8.17 — 모듈 헤더 위치 편집 계약

UI/PositionEntry.lua는 기존 SettingsRegistry.positionModules와 ModuleRegistry의 소유자 연결을 사용합니다. 대상 ID/이름의 병렬 카탈로그를 만들지 않습니다. DescribePositionTargets의 동기 조회 동안 PositionUtils.describing을 설정하고 성공/실패 모두 복원합니다. Preview는 이때 false(유효한 가상 예시)를 반환하며 nil(실제 대상 부재)과 구별합니다. 직접 프레임이 없는 항목은 등록하지 않습니다. 실제 Virtual 생성/앵커·크기·쓰기·apply·reset·lock은 조회에서 실행하지 않습니다. 소유자의 기존 조건은 유지하며 반환 후 헤더에는 ID/이름/경로/진입 모드만 남깁니다.

기존 Navigation.EditorMeta의 경로로 현재 페이지·유닛·부품·분류를 필터하고 ID로 중복을 제거합니다. 연결/읽기 전용 대상은 독립 선택에서 제외합니다. 공유 Navigation HUD는 quest 한 ID를 두 사용 페이지에서 연결합니다. 기본 UI의 frameMover/nativeAlerts와 파티 편의의 generalConvenience 소유자만 별도 연결합니다.

공통 CreateDropdown에 opt-in beforeOpen/menuNavigation/dropdownLabel을 추가합니다. 기존 설정 드롭다운의 저장 경로는 그대로입니다. 탐색 메뉴는 CommitSetting/Changed/진단 Begin·Finish 없이 기존 편집 엔진으로 진입합니다. 바깥 클릭 이벤트는 탐색 메뉴가 보이는 동안만 등록하고 닫힐 때 해제합니다. 기본 UI나 보호 함수의 스크립트를 교체하지 않습니다. 새 상시 검사·OnUpdate·타이머는 없습니다.

새 진입만 E:Enter(id,mode,true)의 엄격 검증을 사용합니다. 실제 대상/핸들이 확인되지 않으면 편집 시작/숨김/통계 시작 없이 거부합니다. 전체 편집기의 기존 호출·첫 대상 대체·Suspend/대상 생성 순서는 보존합니다. unitRoots 모드, 저장·취소·reset·부모/자식 연결·전투/프로필 종료·UsageDiagnostics 결과 전달은 기존 구현입니다.

헤더 버튼은 테마 버튼 132px, 기존 ButtonHeight와 스킨을 사용합니다. 설명+버튼+모듈 토글이 들어가는 폭을 계산하고 본문 폭 600px 미만은 설명 아래에 조작을 둡니다. SetPageScrollLayout에 실제 헤더 높이를 전달합니다. 슬라이더 레이아웃·정규화·입력·화살표 계약은 변경하지 않습니다. 저장 키/스키마/새 위치값은 추가하지 않습니다.

---

# 1.11.8.16 — 기본 도안 알림 위치

원래 AlertFrame 루트와의 공개 앵커 연결이 정상이라면 도안의 native 스택을 유지합니다. 그 연결이 저장 위치를 전달하지 못할 때만 활성 도안 풀의 선두에 저장된 공통 위치 기준점을 적용합니다. 기준점은 UIParent의 KHQOL 소유 숨김 프레임이며 저장 원점 + 기존 10 UI px 간격을 사용합니다. 도안 크기와 별개로 원점이 유지됩니다.

native UpdateAnchors의 후속 관찰과 기존 병합 Queue를 사용합니다. 생성·표시·클릭·대기열·해제 함수를 교체하지 않고, 다른 알림 크기나 외부 프레임 위치를 수정하지 않습니다. 후속 도안은 native 선두 연결을 유지합니다. NativePosition 추적을 재사용하고 pool이 비운 프레임에 이전 앵커를 다시 쓰지 않습니다. 전투·편집 모드·접근/보호/secret 조건을 유지하며 저장 데이터에는 새 필드를 넣지 않습니다.

---

# 1.11.8.15 — 공통 슬라이더 계약

CreateSlider의 반환값은 기존 Slider와 EditBox이며 부모·numberBox·tooltipLabel·inputFeedback 계약을 유지합니다. 화살표는 Slider 소유 자식이고 별도 검색/설정/통계 항목으로 등록하지 않습니다. SkinButton만 재사용하며 CreateButton의 자동 Changed를 중복 호출하지 않습니다.

SliderArrowSize=22, ArrowGap=4, ValueGap=8. 기본 트랙 110·숫자 86, 셀 폭이 줄면 FitSlider가 트랙/입력 폭을 조절합니다. 설정창 왼쪽의 164px 영역은 숫자 62·트랙 42로 맞춥니다. 숫자 입력은 AnchorToSlider로 트랙/오른쪽 버튼 뒤를 따르며 generic/detail/compact reflow가 이 계약을 사용합니다. 숫자 idle FontString과 native focus 편집은 보존합니다.

세 입력은 동일한 normalize/CommitSetting 경로를 사용합니다. 실제 값이 같으면 setter를 호출하지 않습니다. 화살표는 focus-loss 확정 이후 현재 getter를 읽고 D:Begin(...,"arrow")→적용→D:Finish로 한 조작을 기록합니다. Refresh의 SetValue는 setting guard로 입력이 되지 않습니다. 프로필 세대가 바뀐 활성 초안은 취소합니다.

읽기·배치·창 열기는 저장값을 정규화하지 않습니다. 실제 클릭 시 기존 min 기준 격자를 적용하고 custom normalize가 있으면 그대로 호출합니다. 기존 전투/활성 predicate, module 및 LabLock을 소유 Slider에서 판정합니다. 새로운 타이머·OnUpdate·기본 게임 UI 변경·공용 팝업 등록은 없습니다.

---

# KHQOL 1.11.6.5 — 이미지 조준선 계약

사용자 제공 TGA 5개는 KH QOL Labs의 Media/ObjectReticles에서 경로로 로드합니다. 변환·생성하지 않고 원본 해시와 PNG 픽셀을 검증합니다. effect 키에 imageCross/imageDiamond/imageRing/imageSwirl/imageOrbit를 추가하며 기존 키를 변경하지 않습니다.

ObjectHighlightEffects의 이미지 renderer는 공유 효과 프레임에 Texture 하나를 재사용합니다. BLEND/원본 알파/SetVertexColor와 공통 size/alpha/offsetX/offsetY를 사용합니다. 기존 선/입자 효과와 상호 배타적으로 표시하고 Hide/Stop/실패에서 정리합니다. 새 전역 CVar·감지/폴링 엔진·선택/이름표 변경은 없습니다.

기존 약초·광맥·보물상자 분류·퀘스트 제외·실험실 잠금·저장/복원을 유지합니다. 공용 Builder에 X/위치 초기화만 추가하고 Y 기본 -60과 기존 설정은 유지합니다. 실게임 제한과 확인 항목은 RETICLES-1.11.6.5.md가 우선합니다. 아래는 이전 기록입니다.

---

# KHQOL 1.11.6.4 — 순차 XP·Sparkle·공통 생명력 색상 계약

기존 XP segment/StatusBar를 유지하고 questEnd 뒤에 restedXP 길이를 배치합니다. 휴식은 예측 XP/레벨업 계산에 포함하지 않습니다. QuestExperiencePreview의 계산·반납 캐시와 Quest Navigator는 수정하지 않습니다.

Sparkle는 기존 Nameplate 기반 효과 registry의 네 번째 선택지입니다. 독립 절차형 별 4개, 네이티브 Alpha/Scale 그룹, 프레임 풀 재사용, Hide/대상 교체/모듈/잠금 수명에 중단. 외부 미디어·3D 강제 반짝임·OnUpdate 전체 탐색은 없습니다. 이전 설정은 그대로이며 새 기본 카테고리만 Sparkle입니다.

SoftTargetJournal은 핵심 생성 설정과 보조 범위 설정을 구별합니다. 보호된 보조 값은 소유/쓰기 없이 유지하고 제한을 안내합니다. 실제 쓰기·원본 복원·전투·충돌/외부 변경 보호는 유지합니다.

생명력 확정 HEX는 코어 ClassHealthColors 한 곳에 두며 기존 unitFrames.classHealth 프로필 옵션을 재사용합니다. 플레이어/대상/대상의 대상/주시/파티·공격대와 미리보기가 같은 값을 읽습니다. 이름·자원·전역 클래스 색상표는 변경하지 않습니다. 공통 ON은 파티 그라데이션보다 우선하고 기존 그라데이션 저장값은 보존합니다.

기존 Builder/간격/프로필/기본 OFF 정책을 유지합니다. 실제 게임 미검증과 적용 한계는 LAYERS-SPARKLE-1.11.6.4.md가 우선합니다. 아래는 이전 기록입니다.

---

# KHQOL 1.11.6.3 — 직업 색상·완료 퀘스트 XP 확장 계약

직업 색상은 unitFrames.classHealth 한 공통 옵션으로 target/targettarget/focus 플레이어 생명력에만 우선 RGB를 반환합니다. 기존 HealthColor/ApplyBarColor의 갱신·복원 처리를 확장하며 이름/수치/오라/위치/텍스처 경로는 수정하지 않습니다. 기본 OFF, 지정 HEX 18개를 그대로 사용합니다.

퀘스트 XP는 experienceBar.questPreview 보조 객체에서만 조회·캐시합니다. 기존 segment 내부 Texture로 표시하고 실제 XP/휴식 값이나 Quest Navigator 선택·추적을 변경하지 않습니다. 필수 API 미지원·Secret·불완전 로그·불명확한 XP 동기화는 표시를 보류합니다. 시간 경과를 반납 증거로 쓰지 않습니다. 부모 옵션 OFF 시 이벤트 해제와 예약 무효화. 런타임 캐시는 저장하지 않습니다.

두 기능은 독립적이며 기존 Builder/프로필/모듈 활성화 경로를 사용합니다. 새 상위 스위치는 모두 OFF, 기존 사용자 설정은 유지합니다. 실제 게임 NOT TESTED, 상세 API 계약/제한과 체크리스트는 UNIT-XP-1.11.6.3.md에 있습니다. 아래는 이전 릴리스 기록입니다.

---

# KHQOL 1.11.6.2 — 오브젝트 강조 계약

기존 GraphicsJournal과 새 SoftTargetJournal은 서로 다른 CVar/복원 영역을 소유합니다. 실험실/프로필의 기존 objectHighlight 소유자를 유지하고 questSparkles와 gatherEnabled로 독립 제어합니다. 모듈 OFF/재잠금/초기화는 두 journal을 확인합니다.

새 효과는 게임이 고른 softinteract 한 개와 검증된 이름표에 자체 비입력 프레임을 연결합니다. 다른 이름표/아이콘을 직접 숨기지 않습니다. Lueur 소스/미디어/번역/미니맵 스캔은 이식하지 않습니다. 공용 Builder/컨트롤과 한국어 UI를 유지합니다.

모닥불 좌표는 public/Secret 상태를 분리해 수동 진단만 제공합니다. 좌표계가 미검증이므로 화살표/목적지 등록은 없으며 기존 Navigation 상태를 건드리지 않습니다. 상세 검증과 제한은 OBJECTS-1.11.6.2.md가 우선합니다. 아래는 이전 릴리스 기록입니다.

---

# KHQOL 1.11.6.1 — 채팅 편의 확장

배포: KHQOL-1.11.6.1.zip. 기존 계약을 유지하며 Convenience의 대화창 섹션만 확장합니다.

ChatEnhancement는 기존 커서/히스토리/툴팁/URL을 유지하고 프레임별 Alt 이름 클릭만 앞에서 소비합니다. ChatAutomation은 native OnEditBoxPreSendText의 말머리와 confirmed solo→group 인사만 담당합니다. 전역 송신/링크 함수를 교체하지 않습니다.

네 ON/OFF는 general 프로필 설정이며 기본 false입니다. 문구는 기존 globalData.profileCharacters[이름-서버].chatAutomation에 저장해 프로필에서 제외합니다. 별도 SavedVariables 전역/마이그레이션/상시 ticker가 없습니다. 자동 작별 UI/송신은 없습니다.

공용 입력 확정/취소와 Checkbox/EditBox/Button을 재사용하고 대화창 입력을 한 열로 배치해 아코디언 높이에 포함합니다. 상세 검증 범위·알려진 제한은 CHAT-1.11.6.1.md를 따릅니다. 다음은 이전 버전 기록입니다.

---

# KHQOL 1.11.6.0 — 최종 안정화 연결

배포 `KHQOL-1.11.6.0-최종안정화.zip` · 기준 1.11.5.11. 19개 폴더 · 논리 모듈 27개 · 287파일 · Lua 207개 · XML 6개 · 미디어 32개 · 저장 변수 11개.

Labs는 buffReminder/procAlert/objectHighlight를 제공합니다. frameInspector/performanceMonitor 구현·등록·UI/위치/명령 연결을 제거하고 과거 비활성 저장 데이터는 보관합니다. 공통 UI/프로필/Navigation 엔진과 나머지 모듈 기본값은 유지합니다.

QuestNavigator의 점선 표시는 Clock의 기존 todo.navigation.pinLines.visible을 사용합니다. Clock 없는 구성은 비활성, ON/OFF는 기존 지도 갱신 경로로 즉시 반영합니다. 새 저장 키/의존성/엔진/타이머는 없습니다. NoteMapPins는 회전 CVar만 미니맵에 반영하며, ClockTools는 스톱워치 표시 초를 캐시합니다. Core의 구형 버튼 처리는 이름 목록으로 각 존재 여부를 확인합니다.

현재 계약·성능/데이터 검증·보류 항목은 CHANGE-VALIDATION-REPORT.md를 따릅니다. 아래는 **이전 버전 설계 기록**이며 제거 도구/점선 설정/배포 정보는 위의 현재 계약이 우선합니다.

---

# KHQOL 1.11.5.11 — 경로 그리기 계약

설치 ZIP: `KHQOL-1.11.5.11-경로그리기.zip`. Clock은 NoteRouteNavigation 다음/NoteMapPins 앞에 NoteRouteDrawing을 로드합니다. 새 저장 변수는 없습니다. 새 Lua 1개와 native 지도 표시줄을 추가하며 기존 엔진/화살표를 재사용합니다.

입력은 BeginTodoRouteDrawing → OnTodoMapCanvasClick/핀 좌클릭 → AddTodoDrawingPin → 기존 ChangeTodoPinRoute 검증/저장 → native 핀·선·순번/표시줄 갱신 순서입니다. FinishTodoRouteDrawing은 완료 또는 기존 저장 경로 안내로 전환합니다. 일반 입력은 모드 밖에서 그대로 유지합니다.

그리기 중 전체 선택 경로를 미리보기하고 안내 중에는 내 위치→현재 핀→남은 경로를 표시합니다. 새 계약과 검증 범위는 CHANGE-VALIDATION-REPORT.md를 따릅니다. 아래는 **이전 버전 설계 기록**이며 현재의 입력/표시 계약은 이 문단이 우선합니다.

---

# KHQOL 1.11.5.10 — 현재 경유지와 남은 경로 표시

배포: `KHQOL-1.11.5.10-남은경로-안내.zip` · 기준 1.11.5.9.

NotePinRoutes:GetTodoPinRouteDisplayStart는 실제 Navigation 목적지와 선택 경로를 대조합니다. 명시 경로는 세션 index, 일반 노트 안내는 그 핀의 경로 위치를 사용합니다. 표시 캐시는 현재 이전의 핀을 가리고 전체 항목 lookup은 유지합니다. 기본 선은 현재→이후만 그려 기존 진입 구간을 플레이어→현재 선으로 대체합니다.

NoteCoordinates의 기존 driver는 실제 대상이 바뀔 때 공급자의 핀/선을 함께 갱신하고, 단순 이동에서는 선 위치만 갱신합니다. 기존 엔진/화살표/저장 구조·필터·우선순위는 유지합니다. 저장된 전체 route.pinIDs를 잘라 쓰지 않습니다. 이전/재시작/종료 때 현재 상태에서 표시 범위를 다시 계산합니다.

현재 계약은 CHANGE-VALIDATION-REPORT.md를 따릅니다. 다음은 **이전 1.11.5.9 설계 기록**이며 ‘안내 중 전체 과거 선 유지’는 새 정책으로 대체합니다.

---

# KHQOL 1.11.5.9 — 현재 위치와 실제 안내 핀 연결

배포: `KHQOL-1.11.5.9-첫핀-접근안내.zip` · 기준 1.11.5.8.

NotePinRoutes:GetTodoPinLineTarget은 기존 Navigation의 현재 노트 목적지를 읽습니다. 저장 경로와 일반 ForeverNote 안내가 동일한 플레이어 접근선을 사용합니다. Clock/Navigation은 목적지 게시·수동 선택 직후 선을 갱신하고, NoteCoordinates의 기존 driver는 열린 지도에서 이동을 반영합니다. NoteMapPins는 지도 표시 수명에 갱신을 맞춥니다. 새 엔진/HUD/설정/저장 형식은 없습니다.

현재 수정·검증 계약은 CHANGE-VALIDATION-REPORT.md를 따릅니다. 다음은 **기존 1.11.5.8 설계 기록**입니다.

---

# KHQOL 1.11.5.8 — 저장 경로와 기존 Navigation 통합

배포: `KHQOL-1.11.5.8-경로저장-순차안내.zip` · 기준 1.11.5.7.

NoteRouteStore는 계정 공용 콘텐츠와 기존 경로 이전, NoteRouteNavigation은 런타임 순차 안내 상태를 관리합니다. 기존 Navigation 엔진에 명시 경로 선택을 덧씌우고, NavigationUI의 같은 HUD/driver를 사용합니다. NotePinRoutes는 전체 기본 선과 플레이어→현재 구간을 그립니다. 기존 좌표계/지도 공급자/미니맵 풀/프로필 콘텐츠 정책은 재사용합니다.

로드: NoteCoordinates → NoteMapGeometry → **NoteRouteStore → NotePinRoutes → NoteRouteNavigation** → NoteMapPins → NoteMinimapPins → XML/노트 UI. 이후 기존 Clock 초기화가 기본값을 합칩니다. 경로 제어는 사용자 시작 때만 활성화합니다.

우선순위: 명시 경로 > 기존 수동 목적지 > 기존 자동 Quest/ForeverNote. 수동 객체와 native 퀘스트 추적 상태는 덮어쓰지 않습니다. 종료/완료 시 override만 제거하고 최신 정책을 다시 선택합니다.

현재 계약/저장 구조/무결성/갱신 주기/검증은 [변경·검증 보고서](CHANGE-VALIDATION-REPORT.md), 도로 탐색 설계는 [기술 검토](ROAD-NAVIGATION-RESEARCH.md)를 따릅니다. 다음은 **이전 1.11.5.7의 설계 기록**이며 안내 시작/우선순위는 현재 문서를 우선합니다.

---

# KHQOL 1.11.5.7 지도·미니맵 핀 경로

전체 ZIP: `KHQOL-1.11.5.7-지역간경로-미니맵핀.zip`. 공용 ordered pinIDs와 원래 mapID/좌표를 유지하면서 현재 지도에 투영합니다. NoteMapGeometry는 공개 좌표 계산, NoteMinimapPins는 주변/목적지 풀, NotePinRoutes는 순서·안내·점선 표시를 담당합니다. 상세 계약과 제한은 CHANGE-VALIDATION-REPORT.md를 따릅니다.

아래는 이전 버전의 설계 기록입니다.

---

# KHQOL 1.11.5.5 노트 핀 연결선

기존 지도·26px 아이콘·추가/삭제/좌표 편집과 길 안내 엔진을 유지합니다. 새 경로는 계정 공용 노트 mapPinRoutes의 ordered pinIDs이며 일반 핀을 자동 포함하지 않습니다. 표시 설정은 프로필 navigation.pinLines입니다. 색/투명도/굵기는 기존 Builder를 사용합니다.

NotePinRoutes.lua는 노트 ID/좌표를 재사용하며 native MapCanvas 공급자 알림과 같은 scroll child에서만 표시합니다. 최대 128개 선택 핀·512개 재사용 점·비입력 하위 레이어, API 실패 시 선만 숨김. 선 전용 OnUpdate/Ticker는 없습니다. 순서 변경은 Navigation Source를 다시 구성하지 않습니다. 자세한 분석/범위는 CHANGE-VALIDATION-REPORT.md를 따릅니다.

전체 ZIP: `KHQOL-1.11.5.5-지도핀-점선연결.zip`. 아래는 이전 버전의 기록입니다.

---

# KHQOL 1.11.5.2 노트 지도 핀

아이콘을 가리는 추가 배경·링 레이어를 제거합니다. 26×26 프레임에 KHQOL 원본 TGA만 전체 크기로 표시합니다. 풀 재사용 시에도 크기26·전체 UV·흰색·불투명·비탈색·BLEND를 재적용합니다. 원본 미디어 파일은 변경하지 않습니다. 아래 40px 장식은 과거 기록입니다.

---

# KHQOL 1.11.5.1 노트 지도 핀 (과거 기록)

지도 핀은 기존 TGA를 유지하고 40px 프레임 안의 36px 아이콘·어두운 배경·밝은 테두리로 구분합니다. 기본 MapCanvas 최상위 핀 레이어, 고정 화면 크기, 전체 불투명도를 사용합니다. 확대/축소 위치 계산은 기본 핀 시스템에 맡깁니다.

Shift+우클릭은 모달 없이 즉시 추가합니다. 핀 우클릭은 기본 MenuUtil 컨텍스트 메뉴(구형 클라이언트는 드롭다운 메뉴)입니다. 해당 핀 / 지도 내 핀 / 전체 핀을 선택하면 미완료 노트 좌표 항목도 삭제합니다. 메뉴를 열 때 삭제 범위를 스냅샷하고 실행 때 프로필·지도·항목을 검증합니다. 다른 지도나 풀에서 재사용된 핀의 오래된 메뉴는 실행하지 않습니다.

노트 지도 좌표 섹션에 ‘도착한 핀 숨기기’, ‘도착한 핀 다시 표시’를 추가합니다. 기본 도착 반경은 같은 지도 10야드입니다. 노트 내용과 완료 상태는 유지합니다. 기존 최근접 선택에 도착 항목 제외를 연결하며 고정 순번·도로 경로·최단 순회 경로는 계산하지 않습니다. 다음의 1.11.5.0 모달 설계는 과거 기록입니다.

---

# KHQOL 1.11.5.0 노트 지도 좌표 (과거 기록)

1.11.4.13의 아코디언·두 열·헤더 위치 편집 체계를 유지합니다. 기존 노트 페이지에 ‘노트 지도 좌표’ 섹션만 추가합니다. 두 체크박스는 기존 Builder를 사용하며 검색에 등록합니다. 노트 사용 OFF에서는 기능을 실행하지 않습니다.

세계지도 핀은 24×24 KHQOL 미니맵 아이콘입니다. 기본 MapCanvas 핀 풀과 정규화 좌표를 사용합니다. 지도 빈 공간 Shift+우클릭만 처리하고 일반 지도 입력은 유지합니다. 추가는 메모 입력창, 삭제는 확인창을 사용합니다. 확인 중 프로필·목록·항목이 바뀌면 오래된 작업을 취소합니다. 새 위치 편집 대상은 만들지 않습니다.

---

# KHQOL 1.11.4.13 설정 배치

설정·실행 항목이 0~1개인 섹션은 화살표 없이 일반 제목과 항상 펼친 내용으로 표시합니다. 복수 항목과 가변 등록·편집 영역에 작은 화살표를 사용합니다. 설명은 항목 수에서 제외합니다. 설치 상태는 일반 헤더 [?] 툴팁이며 공용 위치 편집은 설정창 헤더에서 제공합니다.

접기·펼치기는 활성 화면의 상위 배치까지 갱신합니다. 화면 자체의 Builder는 현재 내용 높이를 스크롤 호스트에 전달합니다.

공용 Design System v2.0의 색·글꼴·입력 규칙을 유지하고, 접을 수 있는 섹션 앞에 26×26 화살표 버튼과 일반 제목을 사용합니다. 기본 섹션은 펼침, 기존 고급 섹션은 접힘을 유지합니다. 상태는 현재 세션에서만 보관합니다.

입력 옵션은 폭 480 이상에서 두 열을 사용합니다. 긴 내용과 목록·편집기는 전체 폭이며 좁은 창에서는 한 열로 표시합니다. 접힌 행은 공간을 제거하고 검색은 필요한 섹션을 펼칩니다. 데이터·실제 기능 엔진은 바꾸지 않습니다. 아래 과거 기능별 유지보수 규칙을 함께 보존합니다.

---

# KHQOL 1.11.1.0 유지보수 안내

현재 설치·공통 인터페이스·데이터 소유권·파일 위치는 FINAL-HANDOFF.md와 MODULE-CONNECTIONS.md를 따릅니다. 설정 UI의 Design System v2.0 구현을 유지했습니다.

아래는 기준본에서 보존한 과거 기능별 유지보수 규칙입니다. 단일 KHQOL 폴더 경로를 언급하면 현재 소유 애드온 폴더로 대응시킵니다. 과거 검증 문구는 실제 게임 검증 완료를 뜻하지 않습니다.

---

# KHQOL 1.10.9.0 유지보수 규칙

## 1.10.9.9 채팅 입력 내역 탐색

- 범위는 기존 기본 대화창 편의의 일반 ↑/↓ 입력 내역이다. ←/→ mode·아이템/퀘스트 tooltip·URL·시전/아이템 레벨 런타임은 변경하지 않는다.
- 1.10.8.4의 native-only 히스토리 위임을 보완한다. native AddHistoryLine/ClearHistory는 교체하지 않고 후속 훅에서 공개 전송 문구만 기존 Chat.boxes runtime record에 임시 보관한다. 입력창별 기본 32개/공개 한도 최대 128개, 문구 8192 bytes 이내, 연속 중복·공백·secret은 제외한다. 받은 채팅/전체 로그/다른 창 기록 스캔·새 SavedVariables·프로필 포함은 금지한다.
- OnArrowPressed를 새로 설치하지 않는다. 기존 자동완성 해제/복원·SetAltArrowKeyMode 처리는 유지한다. OnKeyDown 후속 훅은 일반 UP/DOWN만 처리하고 native 입력이 끝난 다음 한 번만 공개 SetText를 호출한다. 사용자 정의 방향키 스크립트, 자동완성, modifier 키는 우선한다. UTF-8·링크 문자열을 자르거나 cursor 위치를 계산하지 않고 전송 API는 호출하지 않는다.
- 처음 UP 전 초안과 입력창별 index만 보관한다. UP/DOWN 범위는 clamp하고 마지막 다음에서 초안을 복원한다. 입력 변경/OnChar/붙여넣기/창 닫기/초점 상실/OFF/기록 초기화는 pending write를 폐기한다. 연속 키는 box당 0초 단발 요청 하나로 병합하고 callback 때 최신 활성/포커스/자동완성/보호/외부 스크립트를 다시 확인한다. OnUpdate/Ticker는 추가하지 않는다.
- 재접속/reload/기능 OFF에서 임시 내역은 사라진다. 설치 전 native history 내용을 추출하지 않는다. 모의 키 이벤트/게임 기본 코드 확인은 실제 클라이언트 키보드·IME 검증과 구분한다.

## 1.10.9.8 대상 시전바 외형·착용 아이템 레벨

- CastBar/TargetStyle.lua는 기존 TargetFrame.spellbar의 공개 외형만 꾸민다. targetPosition.enabled 및 X/Y를 유지하고 targetStyle.appearance/icon/spellName을 따로 저장한다. 이전 프로필은 기본값 병합 전에 기존 플레이어 모양을 값으로 복사한다. castTime은 기존 공유 정책을 유지한다. native 값·duration·castID·barType을 읽거나 계산하지 않는다. 기본 SetUnit/이벤트/OnUpdate를 호출·교체·해제하지 않는다.
- 공개 크기·폰트·위치·장식 alpha의 소유권은 기존 BasicUI/UnitFrameDecor의 원본/마지막 적용값 정책을 재사용한다. fill texture/atlas/UV/color는 공개 확인된 원본과 실제 엔진의 마지막 적용값을 보관한다. 엔진의 fileID 변환·색 반올림을 반영하고 외부 변경은 OFF에서 덮어쓰지 않는다.
- 형상·폰트 변경은 전투 밖에서만 한다. native UpdateBarFillTexture/PlayInterruptAnims 후속 훅은 공개 설정 artwork만 쓴다. 비공개 native 색·이미지는 해석하지 않고 마지막 공개 복원값을 유지한다. 채널 방향·기본 시간 문구를 유지하고 없는 시간 영역을 복제하지 않는다. OFF는 소유한 변경만 복원한다.
- EquipmentLevels.lua는 기존 generalConvenience에 equipmentLevels=true 하나만 추가한다. 표준 Character*Slot 19개와 player inventory ID/link를 사용한다. 아이템 레벨은 상세 아이템 API의 actualItemLevel, 구 API에서는 GetItemInfo의 4번째 값이다. 최소 요구 레벨을 표시하지 않는다.
- 자체 FontString만 아이콘 TOP 안쪽 2px/중앙/12px 흰 외곽선으로 붙인다. 빈 슬롯·탄약·미확인 숫자는 표시하지 않는다. slot 클릭·드래그·수량·툴팁·다른 애드온 영역은 변경하지 않는다. 장비 교체·캐릭터창 OnShow·아이템 데이터 완료 이벤트만 사용하며 Ticker/OnUpdate는 추가하지 않는다.
- 미캐시 slot→itemID와 중복 로딩 요청만 런타임에 보관한다. 완료 이벤트에서 현재 장비를 다시 읽고 실패 이벤트는 반복 요청하지 않는다. 전투 중 첫 FontString 생성은 종료 후 재시도한다. 별도 SavedVariables/검사창/가방 변경은 없다.
- 모의 구문/동작/프로필/회귀 검사와 실제 Forever 전투·보호 엔진·렌더링 확인은 구분한다.

## 1.10.9.7 표시·위치 보완

- 미니맵 두 버튼은 HUD 편집 대상이 아니다. 기존 각도·표시 저장을 유지하고 자체 원형 드래그만 사용한다. 과거 positionLocked를 삭제하거나 전체 프로필을 마이그레이션하지 않는다.
- 대상 시전의 controlled 경로는 공개 바/루트 앵커와 사용자 X/Y만 사용한다. native smallSize/haveToT·오라 높이·시전 값을 해석하지 않는다. native SetPoint/AdjustPosition/OnShow 뒤 공개 위치를 다시 적용한다. 전투 중 명시적으로 비보호인 프레임만 허용하고 보호·상태 확인 불가·좌표 제한은 보류한다. native 스크립트·값·unit·updater를 교체하지 않는다.
- UnitFrameStatus는 기존 unitFrames의 target.monsterMarks만 소유한다. UIParent 아래 비보호 장식과 이벤트로만 갱신하며 공개 퀘스트/분류 판정만 표시한다. 별도 스캔·OnUpdate·Ticker·GUID 목록을 만들지 않는다. 생성·앵커·크기는 전투 밖에서 처리하며 전투에는 공개 표시 상태만 바꾼다. 기본 모양·OFF·대상 해제에서는 숨기고 native 장식은 기존 owner 복원 경로를 따른다.
- 상태 프록시는 실제 마크가 없어도 예시 두 개를 제공하고 기존 완료/취소 writer에만 저장한다. 신규 target.monsterMarks 기본값은 기존 MergeDefaults에 보충되고 전체 프로필/전송 schema에서 자동 포함한다.
- 휠 질문은 적용 범위 조사다. 기존 파티 보안 버튼과 캐릭터 주문·역할 프로필을 변경하지 않는다. 기본 플레이어 프레임으로 확장하거나 프로필 입력 메뉴를 삭제하지 않고 안내만 보충한다. 실제 서버 오류 원인을 모의 보안 함수 결과만으로 확정하지 않는다.

## 1.10.9.5 프로필 전송

- `ProfileTransfer.lua`는 기존 Capture/Default/ProfileName/MigrateUnitFrameSettings 계약 위에서 설정만 전송한다. `UI/ProfileTransfer.lua`는 공통 스킨의 명시적 검사·확인 창이다. 새 SavedVariables·프레임워크·외부 라이브러리를 추가하지 않는다.
- 기존 프로필 소유 범위를 허용 목록으로 고정한다. 기본값이 비어 있거나 첫 편집 때 생기는 필드만 감사한 선택 schema로 보충한다. partyFrames 역할/휠, 공용 목록, 캐릭터 주문, 잠금 인증과 런타임/복원 기록을 새 프로필 소유로 바꾸지 않는다. 알 수 없는 기존 원본 데이터는 건드리지 않고 전송에서만 제외한다.
- 전송 포맷 1·scopeVersion 1은 애드온 버전과 별개다. 전용 length-delimited parser와 Base64/Adler-32로 처리한다. load/loadstring, 실행 가능한 역직렬화, 메타테이블·함수·객체·순환 참조를 허용하지 않는다. 입력 350,000자·원문 256 KiB·문자열 8 KiB·깊이 20·노드 30,000 한도를 적용한다.
- 검사 중 쓰기는 금지한다. 유닛 마이그레이션도 복사본에서만 수행한다. 새 프로필 추가 한 번만 commit하며 SaveCurrentProfile/SelectProfile·개인 DB·캐릭터 연결에 쓰지 않는다. UI 버튼은 navigationOnly로 공통 Changed 저장을 호출하지 않는다.
- 미검사/입력 변경/프로필·DB·세대 변경은 확인을 무효화한다. 창 닫기·ESC·프로필 편집 정리·전투 진입에서 문자열과 검사 표를 폐기한다. 전투·편집 중 실행 거절을 유지한다. import 창은 재사용하며 상시 OnUpdate/Ticker를 추가하지 않는다.
- 동일 포맷·다른 애드온/클라이언트는 부분 호환 경고다. 지원 밖 값은 실제 leaf 수로 집계하고 제외하며 현재 기본값으로 보충한다. 향후 포맷/범위 마이그레이션은 Migrate 진입점에서 명시적으로 추가하며 최신 미지원 포맷은 거절한다. 베타/정식 API·SpellID·해상도 호환을 확인 없이 보장하지 않는다.

현재 공통 연결 계약과 다음 단계 연결 예는 [MODULE-CONNECTIONS.md](MODULE-CONNECTIONS.md)를 따른다. 아래 버전별 규칙은 변경 이력이며 현재 연결 변경은 이 문서와 공통 계약이 우선한다.

## 설치와 테마

KHQOL.toc 한 개를 사용하는 단일 애드온. 외부 설정 프레임워크와 기능별 LoD를 사용하지 않는다.
공통 회색 버튼·차콜 배경·절제된 강조색·포함 폰트를 유지한다. 설정 스킨이 게임 HUD의 사용자 색상을 덮어쓰지 않는다.

## 설정 등록과 생성

- `UI/SettingsRegistry.lua`: 페이지·세부 탭·순서·모듈 바로가기·명령어·초기화 범위의 등록 기준.
- `UI/SettingsPresenter.lua`: 등록 순서, 측정한 탭 폭과 줄바꿈, 콘텐츠 생성·캐시·선택 관리.
- `SettingsUI.lua`: 공통 창·사이드바·헤더·스크롤·현재 프로필·하단 초기화.
- `UI.lua`: 공통 컨트롤·입력·스킨·비활성 이유·변경 확정과 갱신.
- 모든 탭의 버튼/패널을 먼저 만들고 builder를 실행한다. 생성 도중 재선택·재진입을 허용하지 않는다. 성공한 페이지를 재사용한다.
- UI 갱신은 KHQOL 소유 설정 컨트롤만 대상으로 한다. UIParent/Blizzard 전체 프레임의 재귀 탐색 금지.

## 본문과 조작

주요 동작 → 위치·잠금·편집 → 크기·모양 → 고급·테스트 순서를 기본으로 한다. 기능에 없는 옵션은 만들지 않는다.
짧은 독립 옵션은 2열, 긴 등록 목록과 중요한 설명은 전체 폭. 부모 OFF 시 자식 행은 유지하고 이유를 안내한다.
모듈 토글과 개별 편의 스위치를 혼동하지 않는다. 경험치 기본 바 숨김처럼 기존 독립 옵션은 독립성을 유지한다.
폭·높이·글자는 px, 배율·투명도는 %. 좌표·계층 우선순위 등 다른 값에 잘못된 단위를 붙이지 않는다.
체크박스·슬라이더·선택 항목은 setter 종료 후 공통 저장·현재 페이지 갱신. 프로필 전환 같은 명령 동작은 일반 값 setter와 구분한다.
일반 입력 Enter/포커스 종료 확정, ESC/화면 종료 취소. 작성 중 초안을 Refresh가 덮어쓰지 않는다. 검증·등록 입력은 명시적 적용/저장 유지.
프로필·실험실 상태 변경 시 KHQOL 소유 초안·색상 창·오래된 콜백을 무효화한다. 다른 UI의 포커스나 색상 창을 일괄 조작하지 않는다.

## 위치와 저장

- `UI/PositionStore.lua`: 공개·유한 좌표, 소유 프레임 안전성, 배율 변환, 기존 앵커 저장, 적용/프로필/설정 갱신 공통 처리.
- `PositionTargets.lua`: 모듈별 기존 DB 형식, 대상 조건, 연결 관계, 크기·미리보기·초기화 adapter.
- `PositionEditor.lua`: 가상 미리보기·핸들·선택·완료·취소와 상태 전환 정리.
- 원본 HUD를 테스트 모드로 실행하여 미리보기를 만들지 않는다. 프레임·미리보기는 재사용하고 종료 시 입력·투명도·표시를 복구한다.
- 연결된 시전·콤보·마나·노트 보조 창은 부모와 함께 이동. 보호된 Blizzard 프레임 자체는 편집 대상으로 추가하지 않는다. 대상의 대상은 비보호 프록시를 드래그하고 완료 후 공개 기본 앵커에 저장 보정을 적용한다.
- 완료는 기존 소유 DB 갱신·잠금·프로필 반영. 취소/ESC/전투는 변경 전 상태 유지. 프로필/모듈/실험실/세계 변화로 오래된 작업을 무효화한다.
- 직접 드래그 종료도 기존 좌표 체계를 유지한다. 창 종료·모듈 OFF·프로필 변경 중인 드래그 정리 경로를 함께 점검한다.
- 설정창 이동 위치는 `KHQOLDB.toolWindows.settings`의 계정 공용 값. 프로필 공통 `settingsWindow` 배율·투명도와 별개. 처음 드래그할 때만 추가하며 화면에 보정한다.

## 데이터와 초기화

SavedVariables 이름과 기본값을 변경하지 않는다. 프로필 적용 시 기존 하위 테이블 참조를 유지한다.
노트 내용·완료 상태·즐겨찾기·알람 문구·버프/NPC/발동 등록 목록과 캐릭터 기준 주문은 기존 공유/개인 범위를 보존한다.
캐릭터 저장 파일의 색상도 기존 프로필 캡처/적용 정책을 유지한다. 파일 위치만 보고 프로필 제외라고 판단하지 않는다.
초기화 범위를 본문·확인창에 명시하고 현재 프로필/세션을 검증한다. 위치·모양·모듈·전체 데이터 초기화를 합치지 않는다.
오브젝트 강조는 OFF와 그래픽 원본 복원·실패 기록 유지가 한 정책이다. 전투/복원 실패 시 삭제를 강행하지 않는다.

## 버프와 알림

`AuraReader.lua`는 등록 대상의 공개 API 판정만 수행한다. 버프 렌더링·등록 편집과 분리한다.
ACTIVE/MISSING/EXPIRING/UNKNOWN을 구분한다. 보호된 nil·오류·불확실 시간은 없음/만료로 해석하지 않는다.
가능하면 개별 주문의 secret 분류를 확인한다. 전역 제한만 제공되면 보수적으로 확인 불가 처리한다. secret 우회·추정 시간 금지.
기존 이벤트/주기에서 필요한 등록 목록만 읽는다. 별도 상시 전체 스캔이나 타이머를 추가하지 않는다.
`UI/AlertLayout.lua`는 유한한 KHQOL 알림의 표시/숨김/좌표 변화에 반응한다. 우선순위가 낮은 겹침만 임시 보정하며 DB 좌표·소리·색상을 바꾸지 않는다.
테스트가 이미 표시 중인 실제 경고를 덮어쓰지 않도록 한다. 전역 큐/스캐너/다른 애드온 프레임 조작 금지.

## 실행 예외와 검증

유닛프레임은 실험실 실행 제한에서 분리했으며 기존 유닛프레임 메뉴와 사용자 ON/OFF를 따른다. 버프 리마인더는 기존 실행 예외를 유지하지만 편집 진입은 실험실 잠금 준수.
프레임 검사기는 페이지 종료 시 정지. 성능 모니터 설정 페이지 종료는 오버레이를 유지하며 도구 닫기는 모듈 OFF·측정 정지.
XP/환경/발동/PvP의 기존 런타임 잠금과 저장형 잠금을 구분한다. 설정창 종료만으로 모든 HUD를 임의 잠금하지 않는다.
검증은 정적·모의·실제 게임을 구분한다. 게임을 실행하지 않았다면 taint·secret·렌더링·성능 통과를 주장하지 않는다.
수정마다 관련 상태 변화·실제 저장 경로를 검증한다. 테스트/개발용 코드를 설치 ZIP에 넣지 않는다.

## 1.10.7.1 추가 규칙

- 설정 등록은 8개 상위/23개 세부 화면. frameMover 바로가기는 interface/basic으로 연결한다.
- 기본창 이동은 기본 UI 본문에 포함하되 상단 모듈 스위치/하단 초기화와 독립. 이동 DB의 계정 범위 유지.
- 유닛 수치 기본 모드는 원본 텍스트를 유지하며 별도 레이어를 만들거나 너비를 측정하지 않는다.
- 직접 수치는 좌우 앵커를 사용한다. secret 너비/높이/계층을 산술·비교·크기 setter에 전달하지 않는다.
- 기본 UI Write/Release는 공개 기준값만 기록하고, 확인 불가 복원 기록은 다음 안전한 이벤트까지 유지한다.
- compact 네이티브 크기가 읽히지 않으면 전체 배치를 보류하여 부분 리사이즈를 피한다.
- 자원 표시 OFF는 막대/수치 및 hover만 숨김. native 클릭 상태는 변경하지 않는다.
- showPower/healthHeight/powerHeight는 옵션 변경 시만 기록. 없는 필드는 기존 총 높이/분할/기본 표시를 유지한다.
- 지역 포커스는 기존 지역 도착 대기 완료와 autoTrack에 연결. 실제 tracker watch/header의 낮은 레벨→거리 순서.
- 지역 이동 뒤 외부 SUPER_TRACKING_CHANGED는 예약 무효화를 먼저 처리한다. 완료/반납 전환·핀·노트 수동 안내 유지.
- 거리/좌표 정보가 늦으면 기존 이벤트에서만 재시도. 추가 타이머/영구 저장 포커스/자동 추적 등록을 만들지 않는다.

## 1.10.8.3 유닛 꾸미기

- UnitFrameDecor는 texture/atlas/texcoord/hit/justify를 자체 공개 기준값과 마지막 쓰기 기록으로 복원한다. BasicUI Write가 이를 지원한다고 가정하지 않는다.
- 1.10.8.4: native RGB/atlas setter 후속 훅에서도 선택한 표시를 유지한다. 재진입 방지 상태는 owner에만 저장하며, 기본 값/수치 갱신 함수는 호출하지 않는다.
- 이름·레벨 기본 앵커와 사용자 앵커를 같은 적용에서 두 번 쓰지 않는다. 자신의 중간 쓰기를 외부 원본 변경으로 기록하지 않는다.
- 보조 유닛은 작은 기본 프레임 schema를 확인한다. 하단은 조건을 확인한 TotemFrame만 보정한다. 표시/숨김·타이머·클릭 엔진은 기본 UI가 소유한다.

- 1.10.8.3: native 체력/자원/원본 텍스트 갱신 함수를 애드온에서 직접 실행하지 않는다. 표시 속성만 복원하고 값 갱신은 게임에 맡긴다. 실제 바 callback 후속 훅은 callback 숫자 인수를 읽지 않는다. 텍스트 훅 등록 상태는 native 바 필드 대신 runtime owner에 둔다.

## 1.10.8.3 통합 유지보수

- 클래스 이름과 토큰을 한꺼번에 secret 판정하지 않는다. 사용할 반환값만 공개 여부를 확인한다.
- 다섯 유닛의 모양은 한 layout 경로를 사용하며 실제 없는 레벨 부품은 생성하지 않는다.
- 1.10.8.4: 간결한 바는 단색 사각 fill을 사용한다. 기본 체력은 녹색, 자원은 공개 자원 종류의 색이며 선택한 체력색·선점 회색을 우선한다. OFF에서 원래 atlas/UV/RGB를 복원한다.
- font 초기화는 compact ON 상태에서도 원본 크기로 복원한다. 모양 복사는 전용 기능/실제 위치/활성을 복사하지 않는다.
- 퀘스트 viewport는 native 섹션 콘텐츠 사용 높이가 아닌 컨테이너/다음 섹션 경계로 계산한다. 요청 병합과 generation/전투 정책을 유지하고 native Update/MarkDirty는 호출하지 않는다.
- 대화창 방향키의 native EditBox mode와 기본 자동완성 방향키 스크립트 조정은 유지한다. 1.10.9.9부터 UP/DOWN은 위의 bounded session mirror로 보완한다. 자동완성·사용자/다른 애드온 스크립트를 덮어쓰지 않고 UTF-8·기존 입력 처리를 유지한다.
- 기력 회복 표시의 설정·검색·지원 함수를 제거했다. 이전 키는 프로필 읽기에서 정리한다.

## 1.10.8.4 표시·입력 회귀

- RGB/UV 복원 packet은 opaque 데이터다. secret인 구성 요소를 비교·계산·문자화하지 않는다. `SetStatusBarColor`/`SetTexCoord`의 AllowedWhenTainted 선언을 확인하고 해당 엔진 setter로만 전달한다.
- FontAsset은 문자열 또는 숫자형 파일 ID일 수 있다. 원래 경로·크기·효과를 보존한다.
- 기본 위협 flash와 PetAttackModeTexture는 compact ON에서 숨기고 OFF에서 최근 native alpha로 복원한다. 위협 수치를 계산하거나 별도 빨간 테두리를 생성하지 않는다.
- 이름/레벨의 후속 native 위치·정렬·폭·폰트 변경 뒤 최신 선택을 적용한다. 전투 중 geometry/font 변경은 보류한다.
- 기본 사망 문구가 있는 대상은 사용자 수치 layer를 숨긴다. 살아 있는 0 체력을 사망으로 임의 분류하지 않는다.
- TotemFrame은 확인한 플레이어 하위 구조에서만 허용한다. native 배치·타이머·소환 취소·표시 상태를 대체하지 않는다.
- 설정 변경 후 한 번의 지연 표시 갱신을 병합한다. 프로필 세대가 바뀌었거나 해당 화면이 보이지 않으면 취소한다. 상시 업데이트를 추가하지 않는다.


## 1.10.8.5 유닛·자원 표시

- 대상·대상의 대상·주시대상 기본색은 `#00A118`. 설정색에서만 NPC 관계·선점 상태와 플레이어 직업을 판정한다. 공개된 UnitIsPlayer / UnitReaction / UnitIsTapDenied를 사용하고 제한된 판정은 녹색으로 유예한다. Lua에서 secret 상태를 비교하지 않는다.
- 중립 대상의 나와의 전투는 UnitAffectingCombat 하나로 추정하지 않는다. 공개 threat 관계 또는 플레이어/소환수 대상 여부로 확인한다. 대상의 대상 중립 NPC는 노란색 유지.
- 전사 C79C6E / 성기사 F58CBA / 사냥꾼 ABD473 / 도적 FFF569 / 사제 FFFFFF / 주술사 0070DE / 마법사 69CCF0 / 흑마법사 9482C9 / 드루이드 FF7D0A를 우선한다. 대상 계열의 class-only 선택은 비활성화. 사용자 지정 RGB는 유지한다.
- RGB/UV/alpha 복원 packet은 비교·계산·출력 없이 C 표시 setter에만 전달한다. SetStatusBarColor·SetTexture·SetAtlas·SetVertexColor 후속 훅의 자체 변경은 owner guard로 차단한다.
- PlayerFrameHealthBarAnimatedLoss의 붉은 감소 표시만 compact에서 alpha로 숨긴다. 값·애니메이션 타이밍·native updater는 수정하지 않으며 OFF에서 복원한다.
- 설정의 유닛 내부 탭은 ScrollFrame 밖 공통 창에 둔다. 선택된 모듈의 fixedHeader만 노출하고 그 높이를 스크롤 영역에서 제외한다. 탭 전환은 초안·색 선택·미리보기 취소 후 즉시 및 다음 화면 갱신한다.
- 대상의 대상 frameX/frameY는 원래 native 앵커에 대한 보정이다. 기본 SetPoint 변경 뒤 최신 원본을 추적하고 반복 적용이 누적되지 않게 한다. 전투/편집 모드에서 위치 쓰기를 보류한다.
- 휴식·전투·native 징표의 위치는 geometry owner로 복원한다. 플레이어 native 징표가 없으면 실제 공개 raid index에만 반응하는 KHQOL Texture를 사용한다. 기본 휴식 애니메이션·전투 표시 조건은 게임에 맡긴다.
- resourceTextMode 기본은 percent, 추가 선택은 current. 제한된 current·percentage는 C FontString formatter로 전달하고 미리 Lua 산술을 하지 않는다. 원래 자원 바 수치와 스윙 동작은 유지한다.
- 자동 거절 3행 배치는 해당 섹션에 한정한다. 파티 예외 두 옵션은 같은 행에 유지하고 파티 거절이 꺼지면 사용만 비활성화한다.


## 1.10.8.6 표시 분리와 대상 효과

- UnitFrameDisplay.lua의 대상·주시 체력 표시는 템플릿 없는 KHQOL StatusBar이다. native GetValue/GetMinMaxValues의 opaque 숫자를 secret 허용 C setter에 전달하며 native 값·범위·updater는 쓰거나 호출하지 않는다. native 체력 geometry·mask는 유지한다.
- 기본 숫자·사망 문구는 GetText/GetTextColor/IsShown 결과를 비교·산술 없이 C text/color/boolean alpha setter에 전달한다. 별도 표시가 native 이름·레벨을 덮지 않도록 main frame 레벨의 BACKGROUND fill과 OVERLAY 글자를 사용한다.
- native resource opacity는 opaque alpha owner로 숨김/복원한다. 값·스크립트·단위 필드는 변경하지 않는다.
- UnitFrameAuras.lua는 기본 AuraContainer의 secure inbound 최대 버프/디버프 수와 small/large size API만 사용한다. 아우라 데이터·목록·시간·비교 판정은 native에 맡긴다. 공개 아군 플레이어/공격 가능한 NPC 판정만 사용하며 unknown에서 기본으로 복원한다.
- aura 설정은 기존 값과 마지막 적용값을 추적해 native configure/anchor 뒤 다시 적용하고 OFF·카테고리 변경 시 최신 기본값을 복원한다. 위치의 공개 원본 확인이 불가능하면 적용을 보류한다. 전투 중 aura 변경은 대기한다.
- 숫자 입력의 idle 표시에는 별도 KHQOL FontString을 사용한다. EditBox native glyph 상태와 분리하되 focus에서는 native cursor/selection/draft를 유지한다. reparent/OnShow/refresh 후 display frame level을 editor보다 높인다.
- 이름 위/아래 정렬에는 4 px 안쪽 여백을 추가하지 않는다. 외부/내부 이름 위치에서는 corner side 선택을 비활성화하고 저장 선호는 보존한다.
- 이름·레벨의 사용자 RGB는 각각 따로 저장한다. native SetTextColor 후속 훅은 원래 RGBA를 opaque 복원 packet으로 보관하며 geometry를 건드리지 않고 선택색을 유지한다.
- settingsWindow.opacity는 창 전체 SetAlpha에 전달하지 않는다. 루트 alpha는 1, 기본 backdrop alpha와 grain alpha에만 적용한다. 배율의 의미는 유지한다.

## 1.10.8.7 위치 편집과 상태 그룹

- 이름 Position/Side 설정 변경은 SetLabelAnchor를 통해 X/Y를 원자적으로 0으로 바꾼다. 이름 좌표 입력 초안은 먼저 취소하고, 레벨·크기·색 변경에는 좌표 초기화를 적용하지 않는다.
- 상태·징표는 statusX/statusY 한 쌍으로 함께 이동한다. 기존 rest/combat/marker 개별 보정은 호환성을 위해 유지한다. 플레이어는 세 아이콘, 나머지 유닛은 실제 공개 raid index에 대응하는 징표를 사용한다. 새 징표 Texture도 compact/OFF 표시 조건을 따른다.
- UnitFramePositions는 읽을 수 있는 기본 바의 rect/scale만 사용해 UIParent 아래에 안전한 자체 프록시를 만든다. protected/forbidden native 유닛 프레임·아우라 자식·목록은 편집기에서 이동하거나 복제하지 않는다. 프록시 art는 타이머 없는 예시이고 편집기에서만 표시한다.
- 상태·징표와 플레이어 buffs/debuffs는 각각 별도 편집 대상이다. 대상은 native AuraContainer 하나이므로 버프/디버프를 함께 이동한다. 명시적으로 선택한 대상 유형만 해당 프록시를 만들고 좌표를 그 유형에 저장한다.
- 드래그 변화량을 UIParent와 바의 scale 비율로 변환한다. 플레이어 aura root의 크기도 기본 30 px 아이콘과 공개 iconScale/parent scale로 맞추며 native iconScale 필드나 aura updater/목록을 수정하지 않는다. native SetScale/SetPoint/UpdateGridLayout 후에는 보정만 재적용한다.
- 대상 AuraContainer의 공개 SetFlowLayoutMirroredVertically로 anchor point와 growth direction을 함께 바꾼다. native Point getter의 결과가 제한되면 공개 SetPoint 인자로 원본을 추적한다. 제한된 outgoing 인자는 기록·비교·계산하지 않고 소유권을 내려놓으며 최신 기본 배치를 보존한다.
- 위치·scale 복원은 자체 재진입 guard를 사용한다. OFF·기본 편집 모드·카테고리 변경 시 마지막 공개 기본 배치를 복원한다. 전투 중 native geometry/scale 변경은 보류한다. 편집기의 저장·취소·전투/세대 변경 보호를 그대로 사용한다.
- 대상의 두 aura 설정은 선택 유형별로 한 패널만 보여 준다. 플레이어 자신의 버프·디버프는 player.auras에 분리한다. 기존 target.auras 값은 이동·삭제·재해석하지 않는다.
- CastBar/Target.lua는 native 대상 spellbar의 값·범위·시전 updater·스크립트를 변경하거나 호출하지 않는다. 공개 native SetPoint 인자로 원본을 추적하고 outside-combat C anchor만 보정한다. compact에서는 보이는 바 하단, 기본 모양에서는 기본 대상 frame 하단을 기준으로 한다. 버프가 위로 이동하면 기본 시전바가 아우라를 따라 위로 가지 않도록 기본 하단 배치 기준을 유지하며 buffsOnTop 등 native control 필드에 쓰지 않는다.
- PositionExtras.lua는 커서 툴팁과 마우스오버 사거리 문구의 상대 보정을 고정 예시에서 편집한다. 실시간 GameTooltip의 정보·owner·활성화 함수를 읽거나 호출하지 않는다. 기본창 5종은 보호된 창 대신 안전한 프록시에서 계정 공용 CENTER/BOTTOMLEFT 위치를 저장하고 FrameMover의 원래 복원·지연 로드 동작에 맡긴다. 변경 없이 저장할 때 닫힌 창의 위치를 새로 지정하지 않는다.
- 전체 위치 대상은 27개 기능군·60개 ID로 대조한다. 모듈·하위 기능·지원 구조/직업·실험실 조건은 유지한다. 두 대상 아우라 유형은 전체 목록에 각각 포함한다. 이름·레벨 및 targettarget 상태는 targettarget 프레임 핸들에 연결하고 부모 변화량을 중복 저장하지 않는다.
- 편집기 대상 선택 메뉴와 선택 항목만 표시 옵션은 숨긴 핸들의 위치 초안을 유지한다. 겹친 항목을 선택하면 해당 핸들만 상단으로 올린다. 빈 HUD·중지된 바는 편집 문구가 읽힐 최소 크기를 사용하고 타이머가 0개인 환경 그룹은 순수 예시를 제공한다.


## 1.10.8.8 설정 경로와 UI 선호

SettingsRegistry의 9개 분류와 기존 모듈 키를 유지한다. unitFrames의 그룹만 독립 페이지로 이동했다. SettingsNavigation은 기존 컨트롤에 경로·안정적 ID·읽기/쓰기·지원 조건·저장 범위를 연결한다. SettingsIndex는 정적 소스 제목이며 사용자 데이터와 게임 상태를 색인하지 않는다. 검색은 입력 이벤트로만 실행하고 프로필 세대/검색 세대로 오래된 결과와 강조를 폐기한다.

SettingsLayout은 기존 builder의 셀과 등록된 컨트롤만 재배치한다. 부모 실제 폭 540 미만에서 1열, 그 이상에서는 기존 2열을 사용한다. 창 크기 변경은 입력 초안 취소 후 UI 레이아웃만 갱신하며 게임 HUD를 재배치하지 않는다. 기존 getter/setter와 입력 확정/취소 정책을 보존한다.

KHQOLDB.toolWindows.preferences의 width/height/unit/part/auraCategory/editorMode/editorFilter만 신규 계정 공용 UI 선호다. 기존 settingsWindow 배율/불투명도와 모듈·레거시 저장 정책을 바꾸지 않는다. 이전 버전의 필드를 삭제하거나 독립 모듈 버전을 일괄 치환하지 않는다.

위치 대상 ID 및 writer는 유지한다. unitFrames.*.root 4개는 보호된 기본 버튼의 공개 경계를 복사하는 읽기 전용 대표 프록시다. 편집 대상 메타데이터로 모듈/유닛/부품에 복귀하며 문자열로 표시 이름을 추측하지 않는다. 미세 이동도 기존 handle의 좌표를 조절하고 Finish에서만 같은 writer에 전달한다.

## 1.10.8.8 오라 배치와 전투

새 행 설정은 기본 OFF. 기존 combined size/position/x/y, 플레이어 buffs/debuffs, 대상 friendlyPlayer/attackableNPC 테이블을 보존하고 누락된 layoutEnabled/perRow/maxRows/growth만 보충한다. 대상의 분리 배치는 동일한 TargetFrameAuraContainerTemplate을 상속하는 XML 템플릿을 사용하여 native secure mixin·필터·버튼·쿨다운을 재사용한다. 게임 private aura group/pool/data를 addon Lua에서 읽지 않는다.

전투 중 ApplyTargetAuras는 이전에 적용한 설정 사본으로 공개 secure inbound size/max/enable만 재적용한다. SetPoint 등 보호된 배치 변경과 사용자 새 설정은 전투 종료 후 반영한다. 플레이어의 기존 공개 grid 버튼은 전투 밖에서만 배치하고 원래 한도·좌표·alpha를 보관/복원한다. native alpha 변경은 행 한도를 유지하고 private aura anchors는 건드리지 않는다.

검사 보고서에서는 기본 XML/secure partition 실행, 실제 렌더링과 모의 코드 검사를 구분한다. 모의 통과 수로 실제 taint 해소를 확정하지 않는다.


## 1.10.8.9

- 플레이어 초기 외형: 검증한 native PlayerFrame_UpdateArt / ToPlayerArt / ToVehicleArt 후속 훅과 entering-world 뒤 다음 프레임 적용. 전투·모듈 OFF를 확인하고 최신 DB를 읽는다. native 함수·체력값·currValue를 직접 호출하거나 변경하지 않는다. 반복 Ticker·상시 폴링은 추가하지 않는다.
- 상태 좌표: 기존 statusX/Y는 보존한다. 표시·개별 변경은 status + rest/combat/marker의 합산 좌표로 처리한다. 개별 초기화는 해당 아이콘의 합산 보정만 0으로 만든다. player 3개, target 징표 1개를 등록하고 기존 전체 핸들도 유지한다.
- 대상 오라: category.separatePositions 기본 OFF로 기존 그룹 배치를 보존한다. ON이면 기존 공통 좌표를 각 kind의 position/x/y로 최초 보충한다. native 선언형 오라 템플릿 두 개를 각각 바에 앵커한다. 행·확장 설정, 타입별 적용 snapshot, 전투 보류와 기본 복원을 유지한다. private aura 데이터나 secret 해석은 추가하지 않는다.
- 정수 표시: 정수 step 컨트롤의 formatter 입력만 반올림한다. 읽기·새로고침은 기존 DB를 변경하지 않는다. PositionStore.Round로 새 드래그 저장을 처리하며 fractional 설정·미니맵 각도는 유지한다.
- 크기 변경: 드래그 중 0.03초 단발 요청 병합. 값·폰트 전체 갱신은 종료 때 수행하고, 진행 중에는 active body 레이아웃만 갱신한다. 캐시된 builder 셀 순서·등록 패널 목록을 사용하며 숨은 페이지는 진입 때 갱신한다. close/release serial로 오래된 콜백을 무효화한다.
- 퀘스트 메뉴: tracker/navigation은 같은 questNavigator 모듈과 DB를 사용한다. route.tab을 검색·복귀 경로에 기록한다. 새 런타임 모듈·SavedVariables는 추가하지 않는다.
- 시전 메뉴: fixedHeader에 player/target 하위 탭, preferences.castUnit에 마지막 선택. route.castUnit을 검색·편집기 복귀에 사용한다. 플레이어 바 모양과 기본 대상 바 이동의 지원 범위를 구분한다.
- 신규 저장값은 기존 모듈 테이블 및 계정 공용 UI preferences 안에만 추가한다. 설치 단위 분리와 특성·파티 프레임은 ROADMAP만 기록한다.
- 문서: README는 현재 사용 안내, CHANGELOG는 보관된 최초 1.1.0부터의 버전별 기록, ROADMAP은 미구현 요청으로 구분한다. 과거 README/CHANGELOG/버전별 문서와 ZIP 이름·TOC·파일 차이를 근거로 기록한다. 이력이 없는 기능 설명·출시일을 추측하지 않는다. 이력 파일을 배포에서 제외하지 않는다.
- 개별 상태 드래그는 UI에 표시하는 합산 좌표를 정수·±400 범위로 저장한 뒤 기존 그룹 보정을 차감한다. 과거 그룹의 소수점 값은 보존할 수 있으며 내부 개별 보정이 소수라도 표시·실제 합산 좌표는 정수다. 단순 설정 새로고침은 원본 저장값을 변경하지 않는다.


## 1.10.8.10

- UI RefreshParentsFor는 KHQOL이 등록한 부모만 탐색하여 루트별 목록과 깊이를 캐시한다. 등록·해당 부모의 SetParent 뒤 revision을 바꾼다. ancestor layoutRefresh를 먼저 적용하고 보이는 부모만 갱신하며 숨은 설정은 재진입 때 현재 값을 반영한다. UIParent·Blizzard 자식은 열거하지 않는다.
- 메뉴·탭·드롭다운/색상 창 열기·검색 결과·편집 진입 버튼은 navigationOnly로 표시한다. 일반 setter는 CommitSetting 후 프로필 저장·표시 갱신을 한 번 실행한다. 선택 변경만으로 전체 프로필 사본을 만들지 않는다.
- 통합 위치 편집의 scoped shortcut은 EditorMeta groupID를 넘겨 group 모드와 해당 모듈/유닛 필터로 연다. 전체 진입은 all을 복원하며 직접 부품 드래그는 기존 part 모드를 유지한다. 저장·취소·전투 취소 정책은 유지한다.
- 툴팁 레이블 영역은 실제 글자 폭과 해당 셀 폭 안에만 생성한다. 체크 레이블 클릭은 기존 getter·availability·CommitSetting을 사용한다. Section hint는 builder reflow 목록에 포함하고 실제 설명이 없으면 mouse를 비활성화한다. 공통 색상 버튼은 swatch-aware preferred width와 변경 한 줄을 유지한다.
- 상점 폭은 공개된 유한 수에만 0.01 UI px 오차 비교를 사용한다. 기본 336 및 마지막 소유 폭을 판정하고 원래 소수점 폭으로 복원한다. 타 애드온·슬롯·페이지 크기 충돌 보호는 유지한다.
- 응급치료는 GetProfessions의 기존 항목이 없을 때만 C_SkillInfo.GetSkillLineInfoByID(129), namespaced index, legacy global skill list 순으로 조회한다. 공개 name/rank/maxRank/skillID/isHeader를 검증하고 헤더를 펼치지 않는다. 배운 실제 항목만 중복 없이 보충한다. 새 폴링은 추가하지 않는다.
- 길 안내 DB의 titleFontSize/progressFontSize는 8~30 정수, 기본 14/12다. 공용 NavigationUI HUD 글자와 완료 제목·높이에 적용한다. 추적기 fontSize와 독립이며 노트의 공용 HUD도 같은 렌더러를 사용한다.
- 체력 숫자는 THICKOUTLINE과 검정 shadow를 사용한다. native 숫자는 공개 font/shadow만 별도 runtime owner에 원본·마지막 적용값을 보관하여 OFF에서 소유한 변경만 복원한다. font 크기·텍스트·바 값·currValue는 변경하지 않는다. native font/shadow 변경은 전투에서 보류하며 사용자·mirror text는 자체 글자에 동일한 대비를 사용한다. secret text의 GetWidth 결과를 읽거나 복사하지 않는다.
- SyncHealthDisplay는 opaque 숫자를 기존 secret-capable C StatusBar setter에 계속 전달한다. InCombatLockdown 중 StatusBar Show/Hide/SetShown은 호출하지 않고 owner.healthVisibilityPending 및 모듈 pending을 표시한다. 기존 PLAYER_REGEN_ENABLED의 ApplySettings에서 현재 range/value와 compact/module 설정을 다시 읽어 표시를 적용한다. OFF 복원에서도 보류 표시를 지운다. 전투 때 저장한 오래된 희망 상태를 재생하지 않는다.
- 모의 검사에는 보호 호출을 실패시키는 combat trap, 값·범위 갱신, 읽기 실패 시 hide 보류, 종료 시 최신 상태, compact/module OFF, 5개 유닛 font 복원을 포함한다. 실제 보호 엔진·FPS·렌더링 검증과 구분한다.


## 1.10.8.11 상점 하단 장식

- MerchantBorderSource는 atlas의 C_Texture.GetAtlasInfo / 구 GetAtlasInfo에서 packed file/filename와 left/right/top/bottom UV를 검증한다. Atlas Texture의 GetTexCoord를 backing file 좌표로 가정하지 않는다. Atlas가 없는 원시 Texture만 원래 GetTexture/GetTexCoord를 사용한다.
- 좌표·크기·alpha는 공개 유한 수만 허용하고 부분 테이블·secret·오류·누락 API는 보류한다. 전체 backing texture를 대체 좌표로 복사하지 않는다. MerchantSupported에서 확인하여 원본 미확인 시 상점 배치에 진입하지 않는다.
- 원래 334×61 UI px 장식의 304 px 왼쪽 몸체와 30 px 오른쪽 끝은 같은 크기로 복사한다. 사이의 330 px 확장은 몸체 오른쪽의 빈 1 px 스트립만 사용한다. 버튼 주변 문양을 넓게 늘이지 않는다. 크기는 실제 공개 원본 폭·높이에서 계산한다.
- 복사 Texture는 각 갱신에서 texture/UV/size/anchor를 다시 적용하여 source 교체를 반영한다. ClearAllPoints 뒤 왼쪽 원본 장식을 기준으로 한 줄로 연결한다. 기본 border의 geometry·atlas는 변경하지 않는다.
- 수리·전체 수리·잡템 판매·길드 수리 버튼의 크기·아이콘·상태·스크립트를 변경하지 않는다. native merchant update의 수리 가능·길드·잡템·재매입 조건을 유지한다. OFF·재매입 전환은 소유한 폭과 border alpha를 복원하고 자체 Texture만 숨긴다.
- 이 변경은 상점 표시 수정에 한정한다. 모듈화 질문에 대한 개발 순서 권고는 별도 보고서에 기록하며 런타임 모듈·설치 구조·저장 정책·파티 프레임을 추가하지 않는다.


## 1.10.9.6 설정 화면 개선

파티·공격대는 common/frames/roles 세 탭에서 공통 표시·크기/배치·클릭/역할 프로필을 나누며 기존 단일 모듈 저장 소유권을 유지한다. 공통 상수 ClassColors는 9개 직업만 제공하고 개인·파티 체력/미리보기/색상 곡선에서 공유한다. 자원색/게임 전역 팔레트/사용자 지정색은 변경하지 않는다.

프로필 전송은 데이터 코드 ProfileTransfer.lua를 그대로 유지하고 UI 창의 표시 계층/레벨만 올린다. 미리보기·위치 편집의 버튼은 자동 축소 뒤에도 중앙에 맞도록 명시 폭으로 배치한다. 편집 결과 경로는 groupFilter에서 선택한 category/group 부분만 표시에서 제거하며 전체 경로 검색/툴팁·안정적 대상 ID·세대 검사·완료/취소 writer는 보존한다.


## 1.11.4.5 안정성 계약

- 일반 목록은 실험실을 제외한다. 설치 상태 [?]는 일반 소개 행 오른쪽에 단일 앵커로 둔다. 바로가기 화살표는 26px 안에서 여백 없이 한 글자를 표시한다.
- 잠금 해제된 자원바는 재사용하는 테두리 프레임과 안내 문구로 이동 상태를 표시하며, 잠금 시 실제 리소스/스윙 표시로 돌아간다.
- 포만감은 PetFrame 직속 PetFrameHappiness의 공개 앵커만 변경한다. compact OFF, 모듈 OFF, 기본 편집 모드에서 소유 값을 복원하고 전투 중 변경은 보류한다.
- 토템은 부모를 바꾸지 않고 첫 아이콘의 기준을 PlayerFrame에 고정한다. 외부 SetPoint/ClearAllPoints는 한 번의 After(0)로 병합한다. 기본 컨테이너 폭/위치가 바뀌어도 기준은 누적되지 않는다.
- 토템·포만감 네이티브 훅은 프레임별 소유 객체를 재사용한다. 공개 참조/부모 계층이 잠시 없어져도 새 훅을 덧붙이지 않는다.
- 공통 Surface는 가능한 경우 PixelUtil.GetNearestPixelSize로 최소 1 물리 픽셀 두께를 적용하고 소유 NineSlice 가장자리의 개별 스냅을 해제한다. PixelUtil 부재 시 기존 1 UI단위 두께를 유지한다. 실제 래스터 결과는 게임에서 확인한다.

픽셀 크기/Backdrop 구조 대조에 사용한 게임 UI 소스: [PixelUtil.lua](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_SharedXML/PixelUtil.lua), [Backdrop.lua](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_SharedXML/Backdrop.lua). Forever의 전체 동작을 Retail 코드와 같다고 가정하지 않으며 지원 함수는 존재 여부와 공개 반환값을 확인한다.

## 1.11.4.6 하위 탭과 토템 편집

하위 탭의 공통 프로필 문구를 선택한 기능의 짧은 설명으로 교체합니다. 상태 경고와 데이터 저장 정책은 유지합니다. 토템 프레임은 프레임 위치 확인 ON에서 전용 테두리를 드래그하며 좌표 ±3000, 좌우 확장 방향을 제공합니다. 네이티브 아이콘·시간·툴팁·우클릭을 유지하고 숨김 프레임의 임시 측정값이나 일시적인 플레이어 크기로 위치 기준을 저장하지 않습니다.

## 1.11.4.7 영혼의 조각과 유닛프레임 이동

영혼의 조각은 항목 6265의 이름·수량·가방 슬롯·커서·위치 잠금을 재확인한 실제 클릭에서만 1개 파괴합니다. 이벤트 자동 파기나 전역 확인창 변경은 없습니다. 최대 수량은 일반·영혼 가방의 전체 칸 수 이내로 입력하며 가방이 바뀌어도 저장값을 자동으로 낮추지 않습니다. 유닛프레임 전용 편집기는 원본 프레임을 움직이지 않는 가상 테두리에서 초안을 편집합니다. 완료 시 현재 프로필에 저장하고 네이티브 루트에 적용하며 취소·전투 진입·세대 변경 시 초안을 폐기합니다.

## 1.11.4.8 프레임 모양 미리보기

네이티브 루트의 여백이 포함된 전체 영역 대신 체력·자원 바의 외곽에 편집 테두리를 맞춥니다. 핸들에 붙은 별도 표시가 드래그와 함께 움직이며 현재 유닛은 진입 시점의 공개 텍스트/네이티브 바 값을 사용하고 없는 유닛은 예시 수치를 표시합니다. 현재 크기·색상·글자와 자원 표시를 반영합니다. 저장 시 바와 루트의 오프셋을 변환하여 기존 좌표 형식을 유지하며 원본 루트는 완료 전까지 이동하지 않습니다.

## 1.11.4.9 화면 좌표와 격자

편집 조작 창의 X/Y는 화면 중앙 (0, 0)에 대한 선택 테두리 중심의 UI px입니다. 오른쪽 X·위쪽 Y를 양수로 사용합니다. 숫자 입력은 현재 테두리와 원하는 화면 좌표의 차이를 기존 이동 처리에 전달하므로 루트 TOPLEFT·모듈 앵커·연결 부품 상대 좌표 저장 형식을 바꾸지 않습니다. 격자는 같은 중앙에서 좌우/상하로 반복하며 선과 텍스처를 재사용하고 편집 종료 시 숨깁니다. 기본 32, 범위 8~128, 간격 4 UI px입니다. 조작 창만 90% 배율로 축소합니다.

## 1.11.4.10 직업 보조 표시·수치 배치·판매·디버프 제외

플레이어의 ‘토템 프레임’ 탭을 ‘직업 보조 표시’로 변경하고 자원바의 탄약/영혼의 조각 설정을 옮깁니다. 실행 주체를 UnitFrames로 분리하되 기존 보조 표시 DB·앵커·초과 1개 클릭 파괴와 잠금/전투 조건을 유지합니다. 별도 저장 변수나 논리 모듈은 추가하지 않습니다.

플레이어·대상의 간결한 프레임에서 체력과 자원 수치를 각각 중앙/왼쪽/오른쪽 및 X/Y로 배치합니다. 기본 중앙·0/0, 범위 ±1000 UI px입니다. 실제 수치와 위치 편집용 모양에 같은 규칙을 적용하며 이름·레벨·루트 위치와 기존 수치 표시 형식은 유지합니다. 게임 기본 양쪽 수치는 하나의 움직일 수 있는 텍스트로 표시하고 비공개 문자열은 연산 없이 C 텍스트 설정기에 전달합니다.

자동판매는 완료된 슬롯의 확인 이벤트를 한 번으로 병합하고 이전 예약을 무효화합니다. 응답이 없을 때 0.05초마다 확인하지만 0.75초 응답 창은 유지합니다. 재전송 없이 기존 아이템 식별·퀘스트·가격·잠금 확인을 유지합니다. 마지막 가방/금액 반영을 위해 최종 수리 판단만 0.05초 미룹니다.

디버프 제외 목록은 기본 빈 맵입니다. 계정 공용 파티 프레임 프로필에 저장하고 복제/전환/초기화를 지원합니다. 네이티브 그룹의 후보 필터가 표시 개수 제한 전에 제외하고 남은 아이콘을 정렬합니다. 애드온은 비공개 오라 데이터나 표시 자식의 위치·크기를 읽지 않습니다. 친화 유닛의 보호된 해로운 효과는 클라이언트가 ID 필터를 허용하지 않으며 NeverSecret 주문만 제외할 수 있습니다. API 준비 실패 시 목록을 보존하고 기본 아이콘으로 돌아갑니다. 고정 예시 미리보기는 주문 ID 필터의 실제 결과를 재현하지 않습니다.

## 1.11.4.11 접기/펼치기 뒤 표시 및 파티 탭

아코디언 클릭은 동기 배치를 유지하고 다음 프레임에 기존 표시 갱신을 예약합니다. 최종 자식 높이/표시 상태가 정리된 뒤 ScrollFrame.UpdateScrollChildRect를 호출합니다. 높이 변경 경로에서도 한 번의 예약으로 합치므로 유닛 프레임뿐 아니라 공통 설정과 파티 전용 아코디언에 적용됩니다. 예약 처리는 현재 페이지를 읽고 창이 숨겨져 있으면 생략하며 재귀적 갱신·지속 타이머를 추가하지 않습니다.

디버프 필터의 동적 상태 문구는 생성 시 문자열을 전달하고 이후 uiControls.Refresh로 갱신합니다. 게임 C API의 텍스트 타입 제약을 모의 검증에도 적용하여 함수/테이블 인수가 문자열로 임의 변환되던 검증 누락을 방지합니다. 실제 스크롤 렌더러와 글꼴 캐시의 최종 결과는 게임에서 확인해야 합니다.

## 1.11.4.12 수치 정렬 및 제외 가능 여부

UnitFrameValueText.LayoutValueText는 플레이어·대상의 체력/자원 수치를 선택한 CENTER/LEFT/RIGHT 바 앵커 하나에 붙입니다. 같은 양쪽 앵커 안의 정렬만 바꾸던 구현을 교체하고 이전 폭을 0으로 풀어 자연 폭으로 표시합니다. 글자나 비밀 데이터의 폭을 읽지 않습니다. 기존 ApplySettings 경로에서 즉시 반영하며 전투 중 배치 변경은 기존 보류 정책을 유지합니다. 위치 편집용 미리보기에도 같은 함수와 배율을 적용합니다.

기존 건강/자원 표시 형식과 저장 필드는 유지합니다. 활성 프로필 GetDB에서 플레이어·대상의 healthTextX/Y 및 powerTextX/Y만 -50~50으로 제한합니다. 범위 밖 값은 가까운 경계, 잘못된 값은 0, 잘못된 정렬은 CENTER로 정리합니다. 다른 프레임·이름·보조 표시 좌표는 바꾸지 않습니다.

PartyFrameDebuffFilter.CanExcludeDebuffID는 기존 공개 C_Secrets 판정을 재사용해 공개 주문만 제외 가능으로 안내합니다. 보호 주문은 저장을 허용하되 제외 불가와 아이콘 유지 문구를 표시합니다. 실제 CustomAuraContainer 후보 필터와 목록 저장 구조는 그대로입니다. 휴식 강화 1229451의 보호 분류는 사용자 화면의 현재 클라이언트 판정에 근거하며 전역 상수로 하드코딩하지 않습니다. [클라이언트 필터 기준](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_AuraContainer/Blizzard_AuraContainerUtil.lua).

## 1.11.4.13 전투 종료 적용과 기본 일괄 판매

PartyFrames.OnCombatEnd는 공용 보류 처리기에 등록된 작업을 중복 소비하지 않습니다. 변경이 없으면 전체 ApplyLatest를 생략하고 역할 프로필·그룹/공격대 단계·기본 프레임 소유권을 확인합니다. 변경이 필요할 때 최신 설정을 한 번 적용합니다. 성공한 RefreshAll 뒤 ConfigureEvents는 버튼 이벤트를 다시 등록하지 않습니다. 실패 후 자기 복원/양보 정책을 유지하고 같은 종료 이벤트에서 다시 시도하지 않습니다. 설정·로드/주문 이벤트는 기존 요청 경로를 유지합니다.

UnitFrames.WithResolvedDB는 동기 적용 도중에만 한 번 정규화한 설정을 재사용합니다. 종료/예외 시 해제하고 프로필 세대·루트 DB·유닛 설정 테이블이 바뀌면 재사용하지 않습니다. 단순 체력 표시/글자 스타일의 전투 보류는 각 표시의 플래그로 관리하고 전투 종료에 RefreshCombatDisplays로 복원합니다. 실제 배치·공개 속성 읽기 실패·모듈 OFF·토템 보호 위치 변경은 기존 전체 적용을 유지합니다. 토템/포만감과 상태 표시 복원은 가벼운 경로에도 포함됩니다.

잡템 판매는 IsSellAllJunkEnabled가 참이고 GetNumJunkItems/SellAllJunkItems가 있는 경우 기본 C_MerchantFrame 일괄 판매를 방문당 한 번 요청합니다. 엔진의 대상 판정을 사용하며 애드온이 슬롯별 판매를 함께 보내지 않습니다. 완료는 남은 잡템 수와 이벤트/0.05초 확인으로 처리하고 2초 응답 기한 뒤 중단합니다. 요청 이후 오류/응답 지연에는 개별 판매로 전환하거나 재요청하지 않습니다. API/기능이 미지원인 경우에만 기존 검사 기반 개별 큐를 사용합니다. 자동 수리는 확인된 완료 뒤 기존 한 번의 판단을 사용합니다. [클라이언트 API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/MerchantFrameDocumentation.lua).


## 1.12.0 설정 탐색 구조 계약

SettingsScreens.lua는 FinalizeInstallation의 기존 모듈 연결·설치 정리 뒤 표시 그룹을 한 번 구성합니다. SettingsRegistry.pages의 테이블 정체성을 유지하며 최상위 5개를 고정합니다. 기존 groups/modules/routes는 논리 소유권·옛 진입·통계 식별을 위한 원본 메타데이터입니다. 이들을 새 UI 모듈로 중복 등록하지 않습니다.

표시 screen ID와 logicalRoute를 분리합니다. 기존 tab/section/unit/part/category/castUnit/sideTarget은 실제 빌더·컨트롤에 전달합니다. 일반/프로필/옛 카테고리와 frameMover·questTracker 등의 별칭은 한 번 정규화합니다. 미설치/잘못된 경로는 공통 설정으로 복귀합니다. 빈 카테고리는 기능을 켜거나 가짜 컨트롤을 만들지 않습니다.

SettingsText.lua는 고정 UI 이름의 표시 변환만 수행합니다. N:ID, 진단 binding, 잠금·아코디언 판정에는 기존 원문·논리 경로를 사용합니다. 사용자 입력이나 등록 이름을 저장/치환하지 않습니다. 관리 화면의 중복 사용 토글은 실제 소유자별 대표 항목으로 정리하고 옛 두 항목 ID는 별칭으로 연결합니다.

공유 초기화는 원래 범위이며 화면별 축소 초기화를 추가하지 않습니다. nativeAlerts/frameMover 등 독립 구현은 기존 페이지 안의 독립 제어를 유지합니다. 실험실은 단일 하위 진입 안에서 기존 잠금 화면과 해제 후 빌더를 재사용합니다. 잠금 전 요청 모듈을 해제 후 선택하며 재잠금 시 보호 조작부를 숨깁니다.

기존 캐시·갱신 수명을 사용합니다. 숨겨진 설정창을 프로필 Refresh로 열지 않고, 화면 전환 시 입력/색상/드롭다운을 기존 정리 경로로 닫습니다. 새 화면별 런타임 스크롤 키만 분리합니다. 상시 폴링·전체 설정 매 프레임 검색은 추가하지 않습니다.

TOC의 SettingsGroups.lua 다음에 SettingsScreens.lua와 SettingsText.lua를 로드합니다. 두 파일은 공통 표시/탐색 helper이며 새 게임 모듈·패키지·SavedVariables가 아닙니다. DevTools 0.4.0은 새 화면을 기존 메뉴 leaf ID와 기존 설정 ID로 연결합니다. UsageControlIDs 두 사본은 기준본과 바이트 단위로 동일합니다.


## 1.12.0.1 카테고리 6개와 family 탐색 영역

최신 사용자 결정에 따라 1.12.0의 최상위 5개 계약을 6개로 대체합니다. character ID는 캐릭터에 유지하고 전투 표시 페이지는 battle ID를 사용합니다. 기존 combat 화면/명령 별칭과 충돌하지 않습니다. 기존 character + screen/tab 요청은 이전 소속 화면 집합을 통해 정규화하여 유닛·부품·대상 선택을 유지합니다.

SettingsPresenter는 각 표시 카테고리의 family 버튼을 독립 familyHost에 한 번 생성합니다. SettingsUI의 familyHeaderViewport가 이를 표시하며 상단 groupHeader에는 2Depth 버튼만 둡니다. 기존 moduleDivider는 카테고리 구분선으로 배치하고 family 영역, 실제 소유자 모듈 상태, 기존 유닛/부품 고정 헤더, 위치 잠금, 본문 순으로 공간을 계산합니다. 별도 게임 모듈·저장 상태·폴링은 추가하지 않습니다.

familyHost는 카테고리 캐시에 속하며 창을 다시 열거나 family를 바꿔도 버튼·빌더를 복제하지 않습니다. 페이지 전환 때 이전 family 영역을 숨기고, 좁은 창에서는 해당 영역의 기존 방식 줄바꿈·선택 위치 보정·마우스 휠을 사용합니다. 공유 소유자의 토글·초기화 범위는 그대로이며 전투/위협 등 다른 소유자는 선택한 실제 owner를 사용합니다.

새 런타임 Lua/TOC 로드 항목은 없습니다. Reports/1.12.0.1의 문서·JSON은 배포 증거이며 TOC에 등록하지 않습니다. DevTools 0.4.0과 진단 카탈로그 두 파일은 기준본 그대로입니다.


## 1.12.0.2 오브젝트 강조·침낭 만료 안내

오브젝트 강조는 기존 objectHighlight 소유자와 프로필 저장 범위를 사용한다. imageDownArrow를 네 번째 선택으로 등록하고 예전 imageSwirl만 명시적으로 이관한다. 다른 설정을 초기화하지 않는다. 납작한 회오리 리소스는 이번 설치본에서 제거하고 256×256 RGBA 하단 화살표를 기존 Media/ObjectReticles에 추가한다. 미디어는 TOC에 로드 항목을 추가하지 않는다.

blink(false), blinkPeriod(1.0)를 기존 objectHighlight 설정에 추가한다. 주기는 0.5~2.0초, 0.5초 단위로 정규화한다. 강조 프레임에 Alpha AnimationGroup 하나를 캐시하여 0~1 승수를 반복한다. 텍스처의 사용자 alpha와 상호작용 상태 감쇠는 별개로 보존한다. .2초 기존 대상 갱신에서 같은 애니메이션을 재시작하지 않는다. 숨김, 대상 교체, 모듈 OFF 시 기존 Stop 경로에서 중지하고 승수를 1로 복원한다. 새 OnUpdate/상시 폴링은 없다.

sleepingBag.expiryAlert(true)는 기존 버프 유지 알림 프로필 설정에 추가한다. 1331671 휴식 진행 추정과 달리 실제 충분한 휴식(429959)의 공개 expirationTime만 사용한다. 기존 FBR 최소 기한 스케줄러에 remaining-120을 전달하므로 추가 반복 타이머가 없다. 정상 관측 시 0<remaining<=120이면 주황색 메시지를 3초 표시한다. UNKNOWN/무기한/지난 만료에는 새 메시지를 만들지 않는다. 일시적 읽기 실패 후 같은 기한을 다시 확인해도 중복 표시하지 않는다. 실제 연장(1초 초과), 확인된 제거 후 재획득, 새 프로필은 새 관측 기간이다. 런타임 중복 방지 상태는 저장하지 않으며 로그인/리로드 때 이미 2분 이내이면 한 번 표시할 수 있다. 침낭 아이콘 사용과 독립이며 buffReminder 및 현재 직업의 common.rested, expiryAlert가 모두 켜져 있어야 한다. 전투 중 읽을 수 없는 시간을 추정하지 않는다.

침낭 획득 알림과 만료 알림은 공통 메시지 빌더를 재사용하되 별도 프레임·숨김 타이머를 사용한다. 기존 획득 알림의 문구·색상·3중첩 조건은 보존한다. 프로필 적용과 모듈 OFF에서 알림 UI/타이머를 정리한다. 새 설정은 ProfileTransfer의 기존 스키마에 포함한다. 등록 버프·사용자 문구·음식·침낭 진행 값의 별도 이관은 없다.

DevTools 0.4.0과 양쪽 진단 카탈로그는 변경하지 않는다. 기존 컨트롤 1,037개의 논리 ID/진단 연결을 비교한다. 새 3개 컨트롤은 설정 검색에 등록되며 이번 고정 진단 카탈로그의 개별 집계 항목은 추가하지 않는다. 새 기능 실행 집계도 추가하지 않는다. 최상위 6개와 소유자·탐색 계약은 1.12.0.1 그대로다.


## 1.12.2.0 탐색·그룹 상태·세계 알림 계약

검색 대표 항목은 기존 실제 컨트롤 ID를 사용한다. 별칭은 searchEntryRoles에 명시한 기능별 동의어만 매칭하며 조상 경로·설명 전체로 확장하지 않는다. 화면·구역 표시 이름은 논리 ID와 분리한다. 탐색은 설정 변경이나 게임 기능 실행으로 계측하지 않는다.

파티/공격대 fadeOutOfRange는 역할별 프레임 프로필의 공통 표시 설정이며 누락값 OFF이다. UnitInRange의 inRange와 checkedRange가 모두 공개 boolean이고 checkedRange=true일 때만 IN/OUT을 확정한다. 연결/생사 확인이 없으면 UNKNOWN이다. 비보호 visualRoot의 독립 배율만 0.5/1로 바꾸므로 버튼의 기존 alpha와 클릭/휠 속성은 보존한다. UNIT_IN_RANGE_UPDATE의 인자는 비교하지 않고 현재 공개 API를 다시 읽는다. 별도 Ticker/OnUpdate는 없다.

오프라인은 연결 false가 확인된 유효 유닛에 한정한다. 기존 deadShade를 사용하고 실제 dead/health 값은 수정하지 않는다. 사망·오프라인에는 추가 범위 흐림을 해제한다. 상태문구는 기존처럼 체력 수치 표시 여부와 별개이다.

세계 알림은 nativeAlerts.shardTransfer.enabled(기존 기본 알림과 동일한 계정 공용 저장 영역, 기본 OFF)로 관리한다. 현재 지원 경로는 SHARD_TRANSFER_IMMINENT_EVENT 전용 기본 확인창이 실제 표시된 사실뿐이다. SHARD_TRANSFER_IMMINENT 단독 이벤트, 임의 인자, 기본 프레임 숨김이나 시간 0만으로 예정/완료를 추론하지 않는다. SHARD_TRANSFER/CANCELLED/세계 이탈은 소유한 알림만 정리하고 성공 문구를 만들지 않는다. 자동 예정 버튼 감지 및 시간 표시는 HOLD이며, 원래 UI를 수정하거나 버튼을 누르지 않는다. 영구 hook은 한 번만 설치하고 OFF이면 즉시 반환하며 관련 이벤트를 모두 해제한다. 시각 알림은 최초 확인 시 생성하고 공통 AlertLayout에 참여한다. 타이머와 저장된 예정 상태는 없다.


## 1.12.2.2 표시 자격·채집 추적·공통 탐색 계약

근접 실전 안내는 도적/전사, 보호·징벌 성기사, 고양 주술사, 표범(768)/곰(5487·9634) 변신 중 야성 드루이드로 한정한다. 특성은 활성 그룹의 세 계열 투자 포인트 중 유일한 양수 최다 계열로 읽고 미투자·동률·오류·secret은 제외한다. 특성 캐시는 기존 특성/주문/세계/변신 이벤트와 프로필 세대로 무효화한다. dungeonOnly 기본 OFF이며 켜면 공개 IsInInstance 결과 party/raid만 허용한다. 미리보기는 이 실전 필터와 독립적이다. 사거리 UNKNOWN을 범위 밖으로 바꾸지 않는다.

약초 찾기(2383)/광물 찾기(2580)는 직업별 common의 기본 항목이다. 전문기술 ID 182/186의 실제 보유가 확인되고 전용 미니맵 추적 항목의 active=false가 확인될 때만 알린다. 기술/추적 UNKNOWN은 미보유·비활성으로 단정하지 않는다. aura 부재만으로 추적 해제를 추정하지 않는다. 기존 사용자 등록 레코드는 삭제하지 않고 런타임/등록 목록에서 중복을 제외하며 신규 common 키가 없을 때만 기존 enabled 선호를 승계한다. 이미 저장된 common false는 유지한다. 추적/기술 변경은 기존 알림 이벤트 경로로 갱신하고 새 상시 폴링은 없다.

왼쪽 공통 그룹(shared)은 캐릭터보다 앞에 위치하며 기존 common/modules 화면 ID와 general 논리 소유자를 그대로 사용한다. 설정·프로필에는 프로필/실험실을 유지한다. 과거 settings+common/modules 경로는 새 위치로 한 번 정규화한다. 검색에서 usage 역할과 modules 화면 대표는 제외하지만 실제 기능 사용 관리 컨트롤/진단 ID는 보존한다. 실제 화면/기능 대표에만 옛 기능 이름 별칭을 연결하고 검색이 모듈 ON/OFF를 변경하지 않는다.


## 1.12.2.12 Range 주문책 캐시·예약 수명 계약

Range:BuildBookSnapshot은 무효화 후 주문책을 한 번 순회하여 ID·이름별 최초 항목을 공유한다. FindSpellBookIndex는 기존의 가장 이른 ID 또는 이름 일치 규칙과 상위 주문 등급 대체를 보존한다. legacy/modern 지원 경로, 공개 값 확인, 탭 32개·인덱스 1024개 한계를 유지한다. 불완전·오류·secret 데이터의 미일치는 부재로 캐시하지 않으며, 0.2초 이후 다음 조회 또는 기존 이벤트에서 다시 확인한다. 프로필 참조·세대가 달라지면 캐시를 버린다. 캐시는 세션 메모리 전용이며 저장 키·진단 ID를 추가하지 않는다.

ClearActionSlotCache()의 기존 전체 무효화 의미는 유지한다. true 인자는 행동 단축바 변경 때만 사용하여 주문책 스냅샷을 보존한다. 주문·특성·장비·세계 등 기존 reach 이벤트는 전체 무효화를 한 번 수행한 뒤 즉시 현재 상태를 갱신한다. SKILL_LINES_CHANGED 자체를 새로 구독하지 않는다.

QueueReachRefresh는 같은 프로필에서 하나의 예약만 유지하며 마지막 관련 이벤트 0.2초 뒤 정보 발행을 재확인한다. 즉시 갱신과 지연 재확인을 모두 유지하여 주문 등급·특성 정보의 지연 반영을 놓치지 않는다. OFF는 취소하고 이전 프로필/세대의 콜백은 무효화한다. 상시 폴링·유닛별 타이머·새 OnUpdate를 추가하지 않는다. 거리 추정·참조 주문 경계·색상 정책·UNKNOWN·직업/특성/변신별 근접 안내 조건은 변경하지 않는다.


## 1.12.2.13 Range 갱신 비용·선택 진단 계약

ReadProfessionSpellRanges는 주문 목록 1회 작성에만 공유하는 전문기술 인덱스 범위다. ValidateReferenceSpell의 직접 호출은 현재 전문기술 정보를 다시 읽는다. 전문기술/지속효과/미학습 제외 정책은 유지하며, 전문기술 범위가 다음 목록이나 프로필에 남지 않는다.

InvalidateSpells는 주문·참조 사거리만 비운다. 주문/특성 이벤트와 지연 재확인은 아이템 메타데이터를 함께 비우지 않는다. BuildItems는 공개 ItemHasRange true/false를 후보 ID별 메모리 캐시로 사용한다. 실제 대상 안/밖/UNKNOWN 값은 매 측정마다 기존 API에서 다시 읽는다. 아이템 데이터 이벤트는 같은 배치에 들어온 ID의 메타데이터만 무효화한다. 불명/secret 메타데이터는 확정값으로 캐시하지 않는다. 원래 Invalidate는 전체 메타데이터 초기화 의미를 유지한다. Bounds는 후보 생성 시 확인한 이름을 재사용하며 새 등급/주문/데이터/프로필 무효화 경로를 유지한다.

DevTools 성능 측정 중에만 Range의 ProfessionInfo/BookCandidates/BuildSpells/BuildItems/Bounds 5개 고정 구간 호출 횟수·공개 debugprofilestop 경과 시간을 세션 메모리에 기록한다. 비활성/미설치 시 계측·타이머·후킹·영구 저장이 없다. 중첩 구간은 포함 시간이므로 합산해 CPU로 표현하지 않는다. 재시작·중지·다른 세션의 토큰을 검증하고 secret/오류/역행 시간은 UNKNOWN으로 취급한다. 기존 진단 이벤트에 SPELLS_CHANGED 등 4개를 측정 중에만 추가한다. 이벤트 인자·검색어·캐릭터/아이템/대상 이름·서버 식별자는 기록하지 않으며 Usage 통계와 분리된 기존 성능 진단의 일시적 자료다.
