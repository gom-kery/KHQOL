# KHQOL 1.12.0.5 현재 완료 상태

단계 0, 1A, 1B, 2A, 별도 B001 수정, 3, 4, 5의 허용 범위 구현·정적/모의 검증을 완료했다. 아래 과거 진행 기록의 '다음/진행'은 각 시점의 기록이며 현재 미완료 상태가 아니다. 현재 결과는 1.12.0.5 / DevTools 0.4.0, 설치 단위 19개, Lua 277개/TOC 19개/XML 8개다. 새 Lua는 SettingsSkin, SettingsInputs, ProfileValues 3개뿐이다.

기존 기능·메뉴·문구·기본값·애니메이션/갱신 주기·명령·좌표·저장/전송 스키마·진단 ID를 유지했다. 프로필 적용 실패 복원과 데이터/참조/선택 설치 비교가 통과했다. 확인된 기준선 오류 B001만 별도 커밋으로 수정했다. 깊은 보호 프레임/지도 버튼/입력 훅/공유 길 안내 리팩토링은 보류한다. 실제 인게임은 NOT TESTED다.

| 변경 묶음 | 복구 커밋 | 공개 진입점 |
| --- | --- | --- |
| 원본 기준선 | 06d337805350253eebe2ff2225eee99912bb352b | 1.12.0.2 전체 |
| 단계 1A Skin | bd377c9295179b048502663735736ce9475b6f38 | 기존 UI 메서드 유지 |
| 단계 1B Inputs | 698b4be7c49d7b94afe1641e8cfd14c2718ebf49 | 색상/입력/취소 메서드 유지 |
| 단계 2A Values | d909ccca589e1a4f7cfd86c10339924cdd672f4b | Copy/Replace/PreserveUnknown 유지 |
| B001 별도 수정 | b9dd3cadd8af2ece67486d56e3f3bdd937d43ab6 | Export/Inspect/Import 유지 |
| 단계 3 검증 기록 | 6af828b53023d9149464a87e0600e45d49cca839 | runtime 변경 없음 |
| 단계 4 Threat UI | 46259495b437d8055c1e39efd6acaafa8671d602 | Threat:BuildSettings 유지 |

최종 버전·문서 커밋과 전체 파일 변경은 별도 제출물의 git-history.txt/changes.patch/changed-files.json에 있다. 다음 작업은 REFACTOR-VALIDATION.md의 인게임 10개 체크리스트다. 원격 push/공개 릴리스/게임 설치 적용은 수행하지 않았다.

---

## 단계별 과거 작업 기록

# KHQOL 1.12.0.5 진행 기록

## 단계 0

- 완료: AGENTS 확인, sources/·이전 ZIP 보존, 별도 소스 복사본/로컬 Git 기준 커밋 생성.
- 완료: 실제 19패키지/274Lua/19TOC/8XML, 논리 모듈 33개와 생명주기 정의 지점 조사.
- 완료: 발견한 기존 검증 36개 묶음을 기준선에서 새로 실행하여 PASS. 1.12.0.2 강조/침낭 검사 6조합도 새로 PASS.
- 진행: 최소 이식 가능한 비교 실행기와 추가 데이터·입력·실패 주입 fixture 확보. 과거 Reports의 PASS를 이번 결과로 전용하지 않는다.

## 다음 변경 묶음

1. 단계 1A: SettingsSkin으로 표면/글꼴/캡션/버튼 외형 이동. 공개 KHQOL.UI 함수, Theme 값, 호출 순서 유지.
2. 1A 검증·커밋 후 1B: 색상/입력 초안 책임 이동. 최소 비교와 관련 입력/슬라이더 회귀를 실행.
3. 단계 2: 순수 프로필 값 helper만 분리. 저장/필터/마이그레이션/적용 transaction 정책은 유지.
4. 단계 3: 재적용/저장/갱신/타이머 관측 전후 비교. 안전한 중복 제거 근거가 없는 경로는 변경하지 않음.
5. 단계 4: Threat 설정 builder를 기존 UI 파일로 이동. 보호 프레임·지도 훅·공유 Navigation 깊은 변경은 보류.
6. 단계 5: 전체 검증, 1.12.0.5 버전·문서·Full ZIP·재실행 자료 정리. DevTools 0.4.0 그대로.

아직 완료하지 않은 항목을 PASS로 표시하지 않는다. 다음 작업은 단계 0의 비교 fixture를 기준선/같은 복사본에서 통과시키는 것이다.

## 단계 1A 완료

SettingsSkin.lua로 글꼴/캡션/페이지 도입/표면/버튼 외형/텍스트 측정을 본문 그대로 이동했다. TOC에서 UI.lua 직후 로드한다. 전체 모의 UI ID 1,390개(컨트롤 1,040개) 및 Full/코어/DevTools 미설치의 데이터·호출·프레임·타이머 관측을 기준선과 비교하여 PASS. 공개 메서드/Theme 값/설정·진단 카탈로그 변경 없음. 실행: verification/check.py --quick --ui, 결과 audit/stage1a-skin.json. 다음: SettingsInputs 분리.

## 단계 1B 완료

SettingsInputs.lua로 색상 transaction/입력 초안·취소·세대 검증을 그대로 이동했다. UI의 공개 메서드/인자/반환/콜백 순서를 유지한다. 비교 fixture 3조합 PASS, 슬라이더/프로필 재접속/전체 페이지·분석 회귀 실행 PASS(모두 변경본 Lua 276개를 로드했음을 로그에서 확인). 실행 결과 audit/stage1b-inputs.json 및 stage1b-regression.json. 다음: 순수 프로필 값 연산만 분리.

## 단계 2A 완료

ProfileValues.lua로 CopyProfileValue/ReplaceProfileValue/PreserveUnknownProfileValue의 순수 연산을 그대로 이동하고 Profiles의 로컬 별칭과 공개 진입점을 유지했다. TOC에서 Profiles 직전 로드한다. Full/코어/DevTools 미설치 비교에서 snapshot 분리·순환·중첩 참조 유지·false/0·미래 확장·A B A·후기 적용 실패 복원 PASS. 결과 audit/stage2a-values.json. 다음: 별도 B001 수정.

## 별도 버그 수정 B001 완료

기준선 Full은 정상, 코어만/Convenience 미설치에서 프로필 내보내기가 buff.food nil 접근으로 실패함을 재현했다. ProfileTransfer.Schema에서 실제 food schema가 있을 때만 placement를 지정하도록 한 줄 guard를 추가했다. 미설치 소유자의 외부 허용 키를 새로 만들지 않는다. 이전 기준선 실패 2조합과 수정본 성공 3조합을 별도 audit/stage2b-transfer-fix.json으로 구분했다. 비어 있지 않은 dormant 등록 목록/미래 키는 유지하고 외부 food 입력을 새로 허용하지 않음을 확인했다. 일반 구조/관측 비교 3조합도 PASS.

## 단계 3 완료(런타임 변경 없음)

Full/코어/DevTools 미설치·단독/UnitFrames·Labs·Convenience·Clock·QuestNavigator·Map 누락/Clock 최소/게임 목록 비활성 Map의 12조합을 기준선/변경본 동일 입력으로 실행했다. 11개 코어 조합은 snapshot·공개 UI 메서드·저장/refresh/reapply·훅·이벤트·타이머·프레임 관측이 같고, 독립 DevTools는 기본 OFF로 정상이다. 기존 재적용은 단순 중복이 아니므로 삭제하지 않았다. mock instrumentation의 수치만으로 실제 CPU/FPS 개선을 주장하지 않는다. 결과 audit/stage3-lifecycle.json. 다음: Threat builder의 기존 UI 파일로 이동.

## 단계 4 완료

Threat:BuildSettings를 Modules/Threat.lua에서 기존 UI/SettingsTab.lua로 본문 그대로 이동했다. 신규 파일/TOC 항목은 없으며 설정 생성/OnHide 정리/사용/초기화의 소유자는 threat 그대로다. 비교 fixture 3조합에서 UI 공개 함수·데이터·호출/타이머/이벤트·프레임 관측 PASS. 결과 audit/stage4-threat.json. UnitFrames/Party/지도/공유 길 안내/입력 훅/스윙 애니메이션은 이번 깊은 변경에서 보류하고 기준 코드 유지. 다음: 최종 전체 비교·버전·배포 문서.
