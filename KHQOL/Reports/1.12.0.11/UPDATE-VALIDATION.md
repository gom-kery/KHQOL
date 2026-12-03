# KHQOL 1.12.0.11 — 채팅·성기사 축복·기본값 개선

기준 1.12.0.10 / 결과 1.12.0.11 / Interface 16001 / DevTools 0.4.0.

## 구현

1. `ChatAutomation:PreSend`: 전투 여부 자체로 말머리를 끄지 않는다. 채팅 제한 API가 공개 false이고 전투 상태를 읽을 수 있으며 입력창이 금지되지 않은 경우에만 기존 가공을 수행한다. 전투 중 보호된/보호 여부를 확인할 수 없는 입력창은 변경하지 않는다. 제한/읽기 불가에서 원문·기본 Enter 경로 유지. 직접 전송/재전송/보호 우회 없음.
2. `BuffReminder/Core.lua`: 기존 마법사 2개 ID와 성기사 축복 19개 ID를 같은 로컬 대체 그룹 구조로 처리한다. 접속 직업의 활성 등록이 있을 때만 기존 batch를 확장한다. 확정 ACTIVE가 있으면 다른 MISSING 알림만 숨기고 실제 상태/만료 임박/사용자 목록을 유지한다.
3. `food.enabled=true`, `food.mode="AUTO"`, `professions.rankGuide.enabled=true`를 기존 defaults 정의에서 변경했다. 저장된 false/MANUAL과 itemID는 보존하며 누락값만 채운다. 부모 모듈 사용 상태를 켜지 않는다.
4. 기존 말머리 도움말을 실제 새 동작에 맞췄다. 새 메뉴/옵션/저장 키/런타임 파일/TOC 로드 항목은 없다.

## 실행 결과

- 실제 채팅 callback: 96시나리오/273 assertion, Full/DevTools 없음/물리적 공유용 PASS. 보호/금지 상태와 API missing/error/nil/secret/비정상 타입 포함. 실제 서버 전송/엔진 taint는 NOT TESTED.
- 축복 그룹: 76 assertion × Full/DevTools 없음/UnitFrames 없음 및 물리적 공유용 PASS. 기존 마법사 44×3 PASS. Convenience 없음은 해당 런타임이 없는 것을 확인.
- 기본값: 8개 비어 있지 않은 fixture ×24 assertion, 각 모의 재접속 PASS. 기존 활성 프로필의 명시값/누락 필드, A/B/A·새 기본 프로필·전송·실패 복원·라이브 참조 보존·.10 전송 문자열 호환 포함. 물리적 공유용도 동일 검사 PASS.
- 기존 10시나리오 713 assertion PASS. 전문기술 숙련 단계/요구 조건/진영별 습득처/노트 등록 309×2, 기존 기술 UI 20/20/15/6 PASS.
- 기존 .10 SavedVariables 합성 fixture를 양 버전에 동일 입력한 12개 설치 조합의 데이터/프로필/전송/수명 계약 비교 PASS. 신규/누락 기본값 변경의 의미는 위 독립 테스트에서 검증했다. 새 기본값을 비교에서 임의 제거하지 않았다.
- 실제 UI 정의 113분기, 1422 index/1039 control 및 기존 ID·경로·진단 연결 동일. 검색 Full195/DevTools 없음195/UnitFrames 없음189/코어만79 및 물리적 공유용189 PASS.
- 음식 선택/창조 음식 제외/조건 불일치/자동 사용 없음 12×2 PASS. 파티 36×3, 창 수명20×2, 강조·침낭6조합, 기존 공유 데이터61계약 PASS.

## 한계와 다음 확인

WoW Forever 실행 세션이 없어 실제 전투·서버 발신·보호 프레임/IME·오라 시전자·시각적 배치·실제 /reload는 NOT TESTED다. mock을 엔진 재현으로 보고하지 않는다. 성기사의 실제 동시 보유/교체는 게임에서 별도 확인해야 한다. 다른 직업 확장 보류는 BUFF-GROUP-RESEARCH.md에 이유를 남긴다.

원본 .10 ZIP/작업본과 sources/, 게임 AddOns/WTF/SavedVariables는 변경하지 않았다. Git Commit/Push/게임 적용/공개 릴리스 없음. 최종 패키지/버전/CRC/바이트 대조는 package-validation.json, 파일별 차이는 CHANGED-FILES.json에 있다.

# 실제 게임 확인과 설치·복구

1. 말머리 ON으로 일반 전투에서 일반·파티·길드·공격대 Enter 발신. 제한이 공개 false이고 입력창이 허용되면 자동 말머리를 유지하는지.
2. 던전·보스 등 제한 상태에서는 원문 전송을 보존하는지. 실제 오류·엔진 taint와 서버 수신은 게임에서 확인해야 함.
3. 한글/아이템 링크/귓속말/IME·자동완성·화살표 기록 및 편의/말머리 ON-OFF 네 조합에서 발신·대상·채널 유지, 중복/지연 전송 없음.
4. 성기사에서 세 축복 등록·활성 후 무보유/각 하나 보유/해제·교체. 일반/상급·여러 등급 및 다른 성기사가 준 축복 확인.
5. 두 축복이 실제 동시에 있으면 하나 제거 후 억제 유지, 마지막 제거 후 누락 복귀. 등록 버프의 만료 임박은 계속 표시되는지.
6. 마법사 갑옷, 읽기 불가 오라, 주술사 무기/토템의 독립 조건이 유지되는지.
7. 기존 OFF/수동 음식/선택 itemID와 숙련 안내 OFF가 업데이트·프로필 A/B/A·실제 /reload 후 유지되는지. 신규/누락 설정만 AUTO/아이콘 ON/안내 ON인지.
8. 자동 음식이 창조된 음식을 제외하고 명시적 아이콘 클릭으로만 사용되는지. 침낭 2분 알림과 3중·10분 이하 재휴식 타이머 유지.
9. 전문기술 버튼 좌클릭·마우스오버의 다음 숙련/요구 조건·진영별 습득처·우클릭 노트 등록, 공유용과 선택 모듈 누락 조합 확인.

게임 종료 후 기존 KHQOL 애드온 폴더를 보관하고 Full 또는 공유용 설치 ZIP 하나의 각 애드온 폴더만 Interface/AddOns 바로 아래에 교체한다. 전달 ZIP 전체를 설치하지 않는다. 공유용 전환 시 기존 KHQOL_UnitFrames/KHQOL_DevTools도 AddOns 밖에 보관하거나 비활성화한다. WTF/SavedVariables는 유지한다. 프로필 초기화/버프 재등록은 필요 없다. 복구는 게임 종료 후 보관한 .10 애드온 폴더로 교체한다.

게임 설치본 적용·Git Commit/Push·공개 릴리스는 수행하지 않았다. 인게임 CPU/FPS 개선율은 측정하지 않았다. 채팅 제한 API와 자료 확인에는 공개 인터페이스만 사용하며 제한 우회는 없다.

## 데이터·성능 검증 방법

기존 사용자 호환성은 .10에서 만든 비어 있지 않은 SavedVariables 합성 fixture를 같은 설치 조합의 기준/후보에 넣어 비교했다. 설정/프로필·복원·참조/자원·이벤트·타이머 관찰은 동일했다. 신규·누락 기본값은 별도 8개 fixture에서 요구값을 직접 검사했다. 신규 설치에서 숙련 안내가 ON인 것은 의도한 기능 활성화이며 신구 전체 자원 수가 항상 같다고 주장하지 않는다. 추가 그룹 관찰은 기존 이벤트/batch 경로의 정적 19 ID 범위이며 새 폴링/매 프레임 검색은 없다. 실제 게임의 지연/CPU/메모리는 NOT TESTED다.

## 공개 진입과 파일

실제 런타임 수정은 Profiles.lua의 숙련 기본값, BuffReminder/Core.lua의 공통 대체 그룹과 음식 기본값, ChatAutomation.lua의 PreSend 허용 조건, ConvenienceDetails.lua의 기존 도움말 네 곳이다. 함수 이동/새 파일/TOC 로드 추가는 없다. PreSend 인자·이벤트 등록, 기존 module/SavedVariables/목록/position/control/diagnostic ID와 프로필/전송 버전은 유지했다. 전체 TOC/Bootstrap 결과 버전과 독립 DevTools 버전을 별도로 대조했다.
