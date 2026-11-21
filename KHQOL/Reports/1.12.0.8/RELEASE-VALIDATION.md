# KHQOL 1.12.0.8 수정·검증 보고서

작성: 2026-11-22 한국 시간. 기준 1.12.0.7 → 결과 1.12.0.8 / Interface 16001 / 독립 DevTools 0.4.0 무변경.

## 기준선·범위

원본 sources/, 이전 작업본, 기준 ZIP, 게임 설치본, 실제 WTF/SavedVariables는 수정하지 않았다. 별도 work-1.12.0.8-fixes/full에서 작업했고 shared는 동일 파일에서 UnitFrames/DevTools 두 패키지만 제외했다. 이 작업은 앞서 전달한 1.12.0.7을 기준으로 한다. 첨부 게임 화면의 1.12.0.6 표기를 기준으로 되돌리지 않았다.

기준 Full ZIP SHA-256: 13ebd5cc9dd70c6dc7125cf57df7b6bdf1019a479f764ad2f4895e1029116ddf.

실행 계약은 기존 모듈/저장/프로필/위치 ID를 사용한다. 새 런타임 파일, 게임 기능 모듈, TOC 로드 항목, DB 스키마/기본값/전송 포맷 변경은 없다. 신규 배포 문서만 Reports/1.12.0.8에 추가했다. 전체 소스 이동은 없다. 버전은 코어 Bootstrap과 기존 18개 KHQOL 패키지 TOC에 적용하며 DevTools TOC/파일은 그대로다.

## 수정과 원인

### 상자 강조

기준 코드는 약초/광석 및 전리품 커서를 처리하지만, 일반 톱니바퀴 커서를 사용하는 상자는 이전에 실제 전리품 출처로 학습한 ID가 아니면 분류하지 못했다. 첫 조회에서 이름을 못 읽어도 같은 GUID/커서의 미확인 결과가 남는 경로도 있었다. 모의에서 재현했다.

공개 GameObject ID/판정, 비퀘스트, 일반 상호작용 커서, 상자 명칭을 함께 확인한다. 한국어 상자/궤짝, 영문 chest/coffer/strongbox/crate 및 기존 지원 명칭 coffre/truhe를 제한적으로 판별한다. 영문 단어 경계를 사용해 chestnut 등을 제외한다. 이름만으로 NPC/문/서비스/미확인 퀘스트를 강조하지 않는다. 명칭 판정은 학습 DB에 기록하지 않으며 실제 일치한 전리품 출처의 기존 증명 절차는 유지한다. 미확인 분류만 기존 틱에서 재확인한다.

한계: 알려지지 않은 명칭/미지원 이름표/공개 오브젝트 판정 또는 퀘스트 상태를 읽을 수 없는 대상은 제외될 수 있다. 실제 서버의 모든 상자에 대한 지원을 확인한 것은 아니다. 실제 첨부 화면의 상자를 게임에서 재시험하지 못했다.

### 포에버 노트 잠금과 공용 HUD

설정의 위치 잠금 행과 정적 검색 항목을 제거했다. 빈 위치 섹션도 남기지 않았다. 노트 창 상단 즐겨찾기 별 왼쪽에 자물쇠 버튼을 두고 기존 프로필별 todo.window.positionLocked를 변경한다. 잠금을 풀고 제목 영역으로 노트를 드래그한다. 잠금 전환 중 드래그는 중단하고 좌표를 기록하며 실제 변경에만 한 번 커밋한다. 프로필 전환 때 아이콘/상태를 현재 DB로 다시 적용한다. 타이머와 유사한 조작이며 타이머의 저장 범위를 복사하지 않았다.

Note 위치 편집은 note 대상만 반환한다. quest 공용 HUD는 questNavigator 소유로 유지하고 퀘스트 길 안내에서만 위치 편집을 제공한다. 퀘스트 패키지가 없으면 노트에 대체 HUD 편집 진입을 생성하지 않는다. 기존 노트 저장 위치 안내·공유 엔진·HUD 저장 좌표/잠금은 삭제하지 않는다.

### 대상 시전바 차단 잔상

원본 HoldFadeOutAnim은 프레임 alpha를 직접 애니메이션하므로 기존 SetAlpha hook만으로 차단 직후 기본 위치의 표시를 막지 못한다. 이 경로를 모의로 재현했다. 이동 표시가 유효할 때 원본의 BACKGROUND/BORDER/ARTWORK/OVERLAY/HIGHLIGHT 그리기 레이어를 가리고, 원본 애니메이션·OnFinished·값 갱신·보호 프레임 위치는 유지했다. 대체 시전바의 기존 0.65초 차단 표시도 유지한다.

공개 boolean 상태만 사용하고 원래 꺼진 레이어와 이후 공개 레이어 요청을 보존/복원한다. API 미지원/읽기 불가/쓰기 거부/무효 쓰기는 대체 표시를 중단하고 원본 복귀 또는 적용 보류 상태를 유지한다. 복원 실패 기록은 지우지 않으며 다음 재적용/해제에서 재시도한다. 훅은 소스 프레임당 한 번이며 상시 폴링을 추가하지 않았다. 원본 애니메이션을 멈추거나 보호 스크립트를 덮어쓰지 않는다.

## 메뉴·식별자·데이터 비교

| 항목 | 결과 |
| --- | --- |
| 최상위 메뉴 | 캐릭터 / 전투 / 퀘스트·지도 / 생활·소통 / 화면·정보 / 설정·프로필, 6개 동일 |
| 노트 설정 검색 행 | todo//////위치/위치 잠금 한 개 제거. 대체 검색 설정이나 가짜 모듈 없음 |
| 노트 잠금 진단 | setting.todo.control013을 노트 창 버튼에서 재사용. 클릭 한 번 집계 및 같은 값 재설정 무집계 모의 PASS |
| 다른 화면/설정 ID | 등록 항목 1390 → 1389, 실제 컨트롤 1040 → 1039. 남은 항목의 제목·논리 경로·표시 경로·scope·설명·kind·진단 ID 동일 |
| 위치 target ID | note/quest 동일. 노트 호출에서는 quest 제외, quest 호출에서는 단일 HUD |
| UsageControlIDs | Core/DevTools 모두 기준과 바이트 동일. SHA-256 1099f805503cb7de5662bb86b5309b2367f16129399c3d2bae6ee991599b949a |
| DevTools | 0.4.0, 전체 파일 기준과 동일 |
| 저장 범위 | 기존 프로필/계정/캐릭터/콘텐츠 범위 동일. 합성 데이터의 전후 계약 snapshot 동일 |
| 공유용 | 물리적 UnitFrames/DevTools 미설치. 기존 프레임 사용 선택/비어 있지 않은 중첩 설정/미래 키 보존, Full 재설치 후 동일 |

공통 계약 검사는 공개 UI 메서드·합성 DB·직업별 목록·노트 콘텐츠·계정 미니맵·프로필/전송/복원·이벤트/타이머 관찰값을 전후 비교한다. 탐색/기본값 보정과 의도된 노트 잠금 사용자 조작은 구분한다. 사용자 실제 데이터/등록 문자열을 수집하지 않았다.

### 추가 요청: 파티·초대

솔로·대상 없음의 좌클릭은 SAY에 “초대 부탁 드립니다!”를 보낸다. 기존 SAY 말머리 정책은 유지한다. 우호 플레이어가 이미 홈 그룹 소속으로 공개 확인되면 전체 이름으로 C_PartyInfo.RequestInviteFromUnit을 한 번 호출한다. 그룹 없는 대상의 InviteUnit, 인스턴스 전용/미확인/적대/NPC/자신 대상 제외, 기존 2초 초대 요청 제한은 유지한다. API 미지원/거부 시 다른 API나 자동 귓속말로 우회하지 않는다. 프레임 Inspector의 익명 주소를 식별자로 사용하거나 기본 메뉴 버튼을 복제하지 않는다.

사용자 확정에 따라 자동 인사 ON인 파티장은 우호 대상 선택 시 초대, 대상이 없으면 인사한다. 자동 인사 OFF인 파티장 초대 모드는 기존과 같다. 일반 파티원의 수동 인사는 기존처럼 자동 인사 ON/OFF와 별개로 동작한다. 수동 인사는 같은 내용/구성원이어도 반복 전송을 요청할 수 있다. 그 기록은 유지하여 아직 예약된 자동 인사와 자동 반복만 중복 방지한다. 게임 자체의 채팅 제한/서버 거부는 우회하지 않는다. 채팅 제한 시 기존 입력을 보존하며 비어 있을 때만 전송하지 않은 SAY/파티 초안을 연다.

파티 버튼 표시의 기존 검색 항목에 파티 참여 요청/참여요청/초대 부탁/초대요청/수동 인사/반복 인사를 추가했다. 새 설정·저장 키·진단 번호는 없다. 기존 feature.party.execute/chat_request/draft의 요청/초안 의미를 유지하며 서버 가입 성공으로 집계하지 않는다.

## 직접 실행한 검증

| 검사 | 방법·근거 | 결과 |
| --- | --- | --- |
| Lua/TOC/XML | Lua 5.1 loadstring; 277 Lua, 19 TOC, 8 XML의 참조/대소문자/중복 로드 검사 | PASS |
| 기존 회귀 | 현재 작업본에서 36개 기존 Python/Lua 스크립트 실행. 원본 기능 회귀 713 assertion 포함. 로그와 integration-tests.json 제공 | PASS |
| 전후 핵심 계약 | 동일 합성 fixture로 12개 설치 조합. 모듈/프로필/전송·실패 복원·참조·미설치 데이터·Labs/CVar 및 생명주기 관찰값 비교 | PASS |
| 화면 생성·식별자 | 모의 113분기 생성, 생성 오류 0. 노트 행 한 개 외 표시/경로/컨트롤/통계 동일 | PASS (모의) |
| 새 수정 | Full/DevTools 없음/UnitFrames 없음/QuestNavigator 없음에서 각각 47/47/47/46검사. 기준선은 각 조합 9개 관련 실패 재현, 수정본 0실패 | PASS (모의) |
| 추가 파티 동작 | Full/DevTools 없음/UnitFrames 없음에서 각 36검사 및 Convenience 없음 1검사. 기준선은 각 19개 요구 차이 관찰, 결과 0실패. 실제 공유용도 같은 fixture | PASS (모의) |
| 물리적 공유용 | 실제 17개 폴더로 새 수정 47검사 및 별도 61개 계약. 비어 있지 않은 Full 데이터로 시작해 프로필 A→B→A 후 Full 재설치 | PASS (모의) |
| 하위 선택/수명 | Full·DevTools 없음에서 각 135회 메뉴 전환 덜컥임 0, scroll 73 유지, 탐색 저장 0. 별도 수명 검사 각 20개 | PASS (모의) |
| 배치 연결 | 7개 설치 조합, mock SetPoint/헤더·3Depth 배치 확인 | PASS (모의) |
| 이전 기능 | 강조 이미지/슬라이더/반짝임/저장 및 침낭 만료·중복방지 6조합; 3중첩 갱신 5조합×26검사 | PASS (모의) |
| 패키지/보존 | 최종 ZIP 경로·CRC·매니페스트·공유 파일 동일성·미디어/라이선스/DevTools 보존 및 기준 ZIP 재해시 | PASS, 별도 package-validation.json |
| 실제 게임 | 픽셀 배치·게임 alpha 애니메이션·전투/서버 이벤트·타 애드온 조합·CPU/FPS | NOT TESTED: 실행 가능한 게임 세션 없음 |

12조합은 Full, 코어만, DevTools 없음, DevTools만, UnitFrames/Labs/Convenience/Clock/QuestNavigator/Map 각각 없음, 코어+Clock 노트 최소, Map 게임 목록 비활성이다. 미설치/OFF/Labs 잠금은 해당 계약 안에서 구분한다. 새 수정 fixture는 숨김 원본의 alpha가 SetAlpha 호출 없이 1이 되는 모델과 기존 1.3초 종료 모델을 사용한다. 실제 클라이언트의 렌더 엔진을 실행한 것은 아니다.

기존 fixture의 기대 환경/명시적 변경 계약을 갱신했다. setup.lua에 새로 쓰는 문서화된 draw-layer API를 모의 구현했고, lock_ui.lua는 노트 행 0개일 때 헤더 높이도 0이어야 한다고 검사한다. 다른 페이지 잠금 기대 조건은 유지했다. party-tests.lua는 새 버전의 대상 없음 SAY/수동 반복 횟수를 정확히 단언하고 역사 버전의 기존 동작도 분리해 검사한다. 버전 단언은 결과 버전에 맞췄다. 최초 환경 누락 실패는 수정 후 해당 검사 및 36개 전체를 재실행하여 통과했다. 과거 보고서 PASS를 재사용하지 않았다.

## 재실행

제출 ZIP의 verification/REPRODUCE.md를 따른다. Python 3 및 requirements.txt의 lupa==2.8이 필요하다. baseline/에 제공한 기준 1.12.0.7 Full ZIP을 풀고 full/에 이번 Full을, shared/에 공유용을 푼 후 이식 가능한 검증을 실행한다. 핵심 신규/전후/공유용 검증 스크립트와 합성 fixture를 포함한다. 역사 기준 폴더에 의존하는 기존 36개 전체 도구는 작업 폴더에 보존하며, 제출본에는 실행 로그를 제공한다.

## 인게임 확인 항목 (모두 NOT TESTED)

1. 첨부 화면과 같은 상자에서 물체 강조 ON 후 하단 화살표/반짝임 표시. 약초·광석도 확인하고 문·NPC·퀘스트 대상은 잘못 강조되지 않는지 확인.
2. 대상 이탈/전투 숨김/모듈 OFF 후 강조·반짝임 정리 및 재진입 확인.
3. 노트 창 상단 자물쇠를 풀어 제목 영역 드래그, 잠금 후 이동 불가, 설정의 잠금 행/빈 구역 제거 확인.
4. 노트 잠금 변경으로 공용 HUD 테두리가 나타나지 않는지 확인. HUD 위치는 퀘스트 길 안내에서만 편집하고 노트 저장 위치 안내는 계속 작동하는지 확인.
5. 적대적 대상의 시전바를 이동한 뒤 차단/연속 차단/대상 교체/전투 중 차단 시 기본 위치 잔상이 없는지 확인.
6. 대상 시전바 위치 기능 OFF 및 모듈 OFF 후 기본 표시 복원 확인. 적용 보류/미지원 안내가 있으면 원본 표시를 확인.
7. 서로 다른 노트 잠금 프로필 A→B→A, /reload, 노트 본문/체크리스트/좌표/계정 미니맵 보존 확인.
8. 솔로 대상 없음 SAY/다른 파티 대상 참여 요청, 자동 인사 후 반복 클릭, 파티장 대상 있음 초대/없음 인사, 기본 메뉴·채팅 제한 확인. Full/공유용 메뉴의 글자/검색/스크롤도 확인. 실제 짧은 멈춤 해결을 확정하지 않음.
9. 3중첩 침낭 10분 이하 재휴식 타이머와 “침낭 버프 2분 후 만료” 중복 없는 알림 확인.

문제 발생 시 기존 애드온 폴더로 교체 복구한다. 사용자 SavedVariables를 삭제해 해결하려 하지 않는다. 모의 호출 수/타이머 수는 실제 성능 향상률이 아니다.

## 네이티브 동작 근거

공개 클라이언트 코드 미러 Gethe/wow-ui-source의 파일을 직접 읽고 참조했다. 서버1.60 실행 결과를 뜻하지 않으며 제3자 구현을 배포 소스에 복사하지 않았다.

- [CastingBarFrame.lua](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_UIPanels_Game/Shared/CastingBarFrame.lua), 조회 blob SHA 6648bf2520d05266952b71fe4cd5a13b68b6d9d9: PlayInterruptAnims의 원본 애니메이션 실행.
- [CastingBarFrameTemplates.xml](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_UIPanels_Game/Shared/CastingBarFrameTemplates.xml), SHA fc4ab18a6c17661a6b42add049b4da930a5c353e: HoldFadeOutAnim의 1초 유지 + 0.3초 fade와 OnFinished.
- [SimpleFrame API](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua): IsDrawLayerEnabled/DisableDrawLayer/SetDrawLayerEnabled. 읽기 결과가 공개 boolean일 때만 사용한다.
- [기본 메뉴 참여 요청](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_UnitPopup/Mainline/UnitPopupUtils.lua), SHA a14180266d0fcce7127a47a68da4b72f1f3885b8: REQUEST_INVITE는 C_PartyInfo.RequestInviteFromUnit(fullName)을 호출한다. [PartyInfo API](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/PartyInfoDocumentation.lua), SHA cc72140499585c97572252528934a49923168907: 유효 초대 대상 및 일부 경우 확인 절차가 필요하다. 이 소스 확인은 실제 1.60.1/71037 API 실행 확인과 구분한다.

최종 파일별 변경/해시/원본 보존 근거는 CHANGED-FILES.json, package-validation.json, SHA256SUMS.txt에 있다. 설치 ZIP에는 검증 fixture/로그/원본 ZIP/개인 데이터/임시 파일을 넣지 않는다.
