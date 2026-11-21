# KHQOL 1.12.0.5 검증

## 실행 환경과 방법

Windows PowerShell / Python 3.13 / lupa 2.8 Lua 5.1. 사용자 데이터 대신 SYNTHETIC 문자열과 비어 있지 않은 값 13/71, false/0, 중첩 37, 계정 Map 값 51, 노트 좌표 .23/.74, 등록 주문 1459/133을 사용한다. 모의 엔진의 프레임/보호 상태/시간/API는 실제 게임과 구분한다.

복구된 과거 실행기 `tests/`는 이번 작업 폴더에 존재함을 확인했다. 현재 기준선에서 다시 실행한 36개 결과를 stage0-recovered에 보존한다. 배포할 최소 재실행 자료는 verification/의 실행기와 fixture다. 원본 사용자의 SavedVariables를 포함하지 않는다.

## 재실행

검증 자료를 풀고 Python 환경에 `python -m pip install -r verification/requirements.txt`로 의존성을 설치한다. Full ZIP과 기준 1.12.0.2 ZIP은 서로 다른 폴더에 풀어 각 경로 바로 아래 KHQOL 폴더가 오게 한다.

```powershell
python verification/check.py --baseline C:/test/1.12.0.2 --candidate C:/test/1.12.0.5 --output C:/test/comparison.json --ui
```

빠른 확인은 `--quick`을 추가한다. 전체 검사는 Full/코어/DevTools 유무·단독/UnitFrames·Labs·Convenience·Clock·QuestNavigator·Map 누락/Clock 노트 최소/게임 목록 비활성 Map을 같은 입력으로 전후 비교한다. `--ui`는 SHAMAN 기준 전체 페이지·기존 유닛/부품/역할·9개 버프 직업 선택을 모의 생성한다.

기존 36개 로컬 회귀: 작업 폴더에서 `python verify.py`. 새 기능 회귀: `python tests/highlight_sleep.py`. 이 두 명령은 별도 로컬 복구 자료이며 최소 배포 실행기에 같은 기능 검사를 연결한다.

## 판정 범위

- 정적: Lua 5.1 구문, TOC/XML/미디어 상대 경로, 의존성과 로드 순서, 공개 함수/컨트롤 경로/진단 연결.
- 모의: MergeDefaults/Copy/Replace, A→B→A, 적용 실패 복원, 콘텐츠와 캐릭터 주문 제외/유지, 손상 문자열/오래된 티켓 거부, 입력 ESC/Enter/세대 차단, 중첩 저장 1회, 동일 부모 갱신 병합, 같은 ON 재적용, 자원/전투 보류 취소, 최소 설치.
- 성능 대체 관측: 같은 모의 시나리오의 snapshot 저장/refresh/reapply 호출, 활성 타이머와 생성 프레임 수. 모의 숫자를 실제 CPU/FPS 개선율로 해석하지 않는다.
- 인게임: NOT TESTED. 게임 설치본과 WTF를 변경하지 않으며 클라이언트 이벤트·보호 API·실제 텍스처/애니메이션·한글 배치 검증을 대체하지 않는다.

## 인게임 핵심 확인(10개)

1. /reload 후 첫 설정 진입과 재열기: 버튼/체크박스 글자와 6카테고리·3Depth 정상.
2. 숫자·색상 편집의 Enter/ESC/이동·창 닫기·프로필 전환 취소와 실제 저장 1회.
3. 서로 다른 프로필 A→B→A, 내보내기/가져오기/재접속 후 외형 유지.
4. 노트 본문·목록·완료·좌표·경로/알람 문구, 버프·NPC·발동 목록 보존.
5. 미니맵·버튼 계정 설정, 역할별 프레임/캐릭터 휠 주문, 사거리 등록 주문 보존.
6. 선택 패키지 누락/게임 목록 비활성/모듈 OFF/실험실 잠금 상태와 검색·위치 대상 구분.
7. 전투 중 유닛/파티 크기·배치 보류와 전투 종료 후 최신 설정, Blizzard UI 복원.
8. 퀘스트·노트 공유 길 안내의 수동/경로/자동 우선순위와 지도 재열기.
9. 하단 화살표·크기/투명도/X/Y 순서, 반짝임 4주기·대상 이탈/OFF/프로필 변경 정리.
10. 침낭 2분 알림 중복/연장/UNKNOWN 처리, 음식·버프 드래그 등록, 위협 테스트·음성 정상.

## 적용·복구

게임을 종료하고 현재 AddOns 폴더를 보관한 뒤 검증된 Full ZIP의 동일 19개 폴더를 교체한다. 실제 WTF/SavedVariables는 사용자가 별도로 보관한다. 문제가 있으면 게임을 종료하고 기준 1.12.0.2의 19개 폴더로 되돌린다. 이번 작업은 저장 스키마를 바꾸지 않는다. 테스트·로그·Git·합성 fixture는 설치 Full ZIP에 포함하지 않는다. 역사 Reports는 원래 자료로 보존한다.


## 최종 실행 결과 — 2026-11-21

| 검사 | 기준선 1.12.0.2 | 결과 1.12.0.5 | 방법 |
| --- | --- | --- | --- |
| Lua/TOC/XML | 274/19/8 | 277/19/8 PASS | Lua 5.1 컴파일, XML 및 경로 대소문자/중복 로드 검사 |
| 기존 회귀 | 36묶음 PASS | 같은 36묶음 PASS | 현재 작업 폴더에서 전후 새 실행 |
| 선택 설치 | 12조합 PASS | 같은 12조합 PASS | Full/코어/독립 DevTools 및 대표 누락/비활성 조합 |
| 공개 UI 메서드·모듈 | 65/33 | 동일 PASS | 런타임 공개 함수 집합/등록 순서 비교 |
| 화면 생성 | 113분기/1,390항목/1,040컨트롤 | 동일 PASS | SHAMAN 전체·기존 유닛/부품/역할·9직업 선택, 생성 실패 0 |
| 경로·문구·진단 | 기존 ID | 동일 PASS | title/logicalTitle/path/route/scope/description/종류/metric 비교 |
| 1.12.0.2 강조·침낭 | 6조합 PASS | 같은 6조합 PASS | 실제 갱신 타이머 경계·중복/UNKNOWN/OFF·프로필/새 런타임 복원 |
| 이전 전송 문자열 | 실제 1.12.0.2 문자열 생성 | Full/코어/Convenience 미설치로 가져오기 PASS | 기존 포맷/체크섬/검사/새 프로필 정책 |
| B001 | 코어·Convenience 미설치 내보내기 FAIL | 3조합 모두 PASS | 기준선 실패를 별도 재현, 외부 food 허용 키 확대 없음 |
| 함수 이동 | 원본 본문 | 4개 이동 범위와 나머지 본문 동일 PASS | byte 단위 소스 대조 |
| 미디어/출처/DevTools/카탈로그 | 원본 | 동일 PASS | 바이트 대조 |
| 실제 게임 | NOT TESTED | NOT TESTED | 실제 클라이언트·서버를 실행/조작하지 않음 |

추가 fixture는 전송 깊이·타입·비유한수·문자열 한도 거부, 잠금→해제→재잠금 시 요청 ON 보존, CVar 쓰기 거절 기록 유지(실험실 미설치 포함), 외부 CVar 변경 보존을 확인했다. 소스만 확인한 깊은 보호 API/실제 이벤트·배치는 이 표의 모의 PASS에 포함하지 않는다.

### 재실행 추가 명령

```powershell
python verification/feature_check.py --baseline C:/test/1.12.0.2 --candidate C:/test/1.12.0.5 --output C:/test/features.json
python verification/transfer_partial.py --baseline C:/test/1.12.0.2 --candidate C:/test/1.12.0.5 --output C:/test/partial.json
python verification/transfer_compat.py --baseline C:/test/1.12.0.2 --candidate C:/test/1.12.0.5 --output C:/test/compat.json
```

### 관측 수치와 한계

Full 합성 시나리오에서 snapshot capture 1회, 병합 display refresh 1회, 같은 ON 재적용 2회로 전후 동일했다. 종료 지점의 미취소 모의 타이머는 7개, OnUpdate가 할당된 모의 객체는 5개였다. 프레임·리전 등을 모두 포함하는 mock 객체는 4,891개, 시나리오 중 hooksecurefunc 호출 1,094회/HookScript 호출 4,942회/이벤트 등록 요청 1,416회/해제 요청 391회/타이머 요청 54회로 동일했다. 이 수치는 특정 합성 조작 전체의 누적 요청과 끝 지점 상태이며 동시 실행량이나 실제 게임 프레임 수가 아니다. 계측 래퍼 자체의 비용이 있으므로 실제 CPU·메모리·FPS 개선율은 측정하지 않았다. 다른 설치 조합별 값은 evidence/final-comparison.json에 있다.

원본 기준 ZIP·작업 트리와 사용자 sources/를 유지했다. Full ZIP에는 현재 19개 애드온과 문서만 포함한다. 재실행 코드/합성 fixture/새 검증 JSON/patch/복구 기준 ZIP은 별도 전체 제출 ZIP에 있다. 기존 역사 Reports는 그대로 보존한다.
