# 검증 결과 — 2026-10-15 (Asia/Seoul)

| 검사 | 결과·근거 |
|---|---|
| Flutter/Dart | 3.41.6 stable / 3.11.4 |
| 의존성 설치 | 성공, supabase_flutter 2.18.3 잠금 파일 반영 |
| Dart 포맷 | lib·test 8파일 최종 검사: 0 changed, 통과 |
| flutter analyze --no-pub | No issues found |
| flutter test --no-pub --timeout 30s | **5개 통과** |
| PostgreSQL 마이그레이션 | 임시 PGlite 0.5.10의 PostgreSQL 엔진에서 적용 성공 |
| 가상 seed | 최초·반복 실행 성공 |
| SQL 보안·상태 검증 | `supabase/tests/security.sql` **27개 검증 통과**, rollback |
| 의료진 웹 릴리스 | 최종 소스로 build web 성공, 최대 파일 7,155,824 bytes (<25 MiB) |
| 실제 브라우저 | 의료진 로그인 렌더링·접근성 요소·빈 입력 거부 확인 |
| 환자 Android debug APK | build apk --debug 성공 (첫 Gradle 빌드 430.2초), 실제 설정 미포함 |
| PowerShell 배포 준비 스크립트 | 구문 분석 성공, 실제 Cloud 배포 미실행 |
| Android SDK | 36.1.0, Java 21.0.9 확인, 일부 Android 라이선스 미동의 |
| 연결 Android 기기 | 없음, 실제 기기 통합 테스트 미실행 |

Flutter 테스트는 역할별 단계 표시, KST의 날짜·연도 경계, 작은 화면(390×844)과 1.8배 글자,
환자 화면의 내부 메모 비노출, 두 채널의 로그인 검증을 확인합니다.

SQL 테스트는 실제 PostgreSQL의 anon/authenticated 역할과 RLS를 사용합니다.
Auth 서비스 대신 테스트 전용 auth.uid()·auth.users를 임시 엔진에 정의했습니다.
따라서 Supabase Cloud의 실제 Auth 설정·PostgREST grants·WebSocket 전달을 검증한 결과는 아닙니다.
클라우드에서도 같은 SQL 테스트와 배포 안내의 두 기기 시나리오를 실행해야 합니다.

가짜 공개 URL/키로 만든 웹 빌드는 로그인 화면 확인용입니다. 로그인 성공·실시간 연동 성공을 가장하지 않습니다.
최초 Cloud 코드 검증 APK는 실제 URL·키가 없어 설정 안내만 표시했습니다. 아래 후속 검증에서 로그인 없는 로컬 시연 APK로 다시 빌드했습니다.
실제 서비스에는 사용자 프로젝트 URL·publishable key로 `scripts/build-demo.ps1`을 실행해 재빌드하세요.
브라우저 증거: [로그인 입력 검증 화면](login-validation.png).

테스트 중 발견한 가상 seed UUID 변환 오류와 위젯 테스트 종료 대기는 수정 후 관련 검사를 재실행했습니다.
원인·재발 방지는 AGENTS.md의 BUG-20261015-01~03에 기록했습니다.
원본 디자인 작업은 수정하지 않았고 main 병합·푸시·외부 프로젝트 생성·배포는 수행하지 않았습니다.

## 로그인 없는 시연 모드 추가 검증

정적 분석 지적 0, Flutter 테스트 총 7개 통과. 추가 테스트는 입력 없이 바로 진입·역할 전환·가상 저장소의 역할 제한·동시 수정 충돌·버전별 안내 확인을 검증합니다. 로컬 시연은 Supabase 네트워크를 호출하지 않고 현재 실행의 메모리 데이터만 사용합니다. Cloud 모드의 RLS와 로그인은 유지합니다.

후속 웹 릴리스 빌드·Android debug APK 빌드(29.0초) 성공. 실제 브라우저에서 입력 없는 진입 → 간호사 전환 → 준비/이동 변경 → 환자 전환 → 안내 확인을 검증했습니다. [검증 화면](no-login-preview.png).

## 2026-10-18 — 10/18 UI 실제 앱·웹 연결

| 검사 | 결과 |
|---|---|
| Dart format lib test | 최종 15파일, 0 changed |
| flutter analyze --no-pub | No issues found |
| flutter test --no-pub --timeout 45s | **18개 통과** |
| PostgreSQL 검증 | 두 마이그레이션 적용·가상 seed 최초/반복 성공, 기존 27개 + 신규 15개 = **42개 통과** |
| 웹 release | 최종 코드 빌드 성공(48.3초), 최대 파일 글꼴 10,415,532 bytes (<25 MiB) |
| Android debug APK | 최종 코드 빌드 성공(18.3초), build/app/outputs/flutter-apk/app-debug.apk |
| 실제 브라우저 | 로그인 없는 진입, 의료진 수술방 선택, 안내 편집, 환자 알림 선택→guidance 내용 반영 확인 |
| 문서 동기화 | AGENTS.md·CLAUDE.local.md SHA-256 일치 |

8개 환자 페이지를 각각 412×892에서 렌더링하고, 간호사 안내 저장→환자 알림→해당 안내 화면을 위젯 테스트로 검증했습니다.
기존 역할·동시 변경 충돌·안내 확인 상태·좁은 화면/큰 글씨 검사도 유지했습니다.
날짜 경계의 예상시간 표시는 자정·연도 경계 테스트로 확인했습니다.
SQL은 PGlite 0.5.10의 실제 PostgreSQL 엔진이지만 Auth 서비스는 테스트용 대체입니다.
Cloud Auth·PostgREST·서로 다른 기기의 Realtime 전달, Android 실기기 실행, 외부 배포는 프로젝트 인증/연결 기기가 없어 **미실행**입니다.
웹 빌드의 CupertinoIcons 글꼴 탐색 경고는 남아 있으나 해당 아이콘을 사용하지 않으며 SVG와 로컬 Noto 글꼴의 실제 렌더링을 확인했습니다.

브라우저 증거: [의료진 웹](figma-1018-web.png), [변경된 환자 안내](figma-1018-guidance.png).
연결·Cloud 적용 안내: [10/18 연결 문서](figma-1018-integration.md).

## 의료진 화면 통합 후 검증 — 2026-10-18

- 분석 지적 0, 전체 Flutter 테스트 18개 통과. 추가 보완한 통합 의료진의 전체 단계 전환 테스트를 포함해 preview_test.dart 2개 재검증 통과.
- 웹 릴리스 재빌드 성공(47.2초). 실제 브라우저에서 환자/의료진 선택만 남아 있고 상세에 단계·안내·예상시간·일정 버튼이 함께 표시됨을 확인.
- Cloud 권한 SQL은 변경하지 않았으며 실제 Cloud 재검증은 설정 미제공으로 미실행.
- 화면 증거: [통합 의료진 화면](unified-staff-preview.png).
- Android debug APK도 통합 의료진 소스로 재빌드 성공(17.6초). 실기기 실행은 연결 기기가 없어 미실행.

## 2026-10-19 — 웹/에뮬레이터 실제 서버 연결 준비

- Pixel_9a 에뮬레이터를 실행하고 adb에서 emulator-5554 device 연결 확인.
- run-realtime-demo.ps1 PowerShell 구문 검사 통과, 실제 config/demo.json 누락 시 실행 차단 검사 통과.
- 기존 로컬 시연과 다른 포트(8342)로 Cloud 웹 실행을 분리. 앱은 같은 설정으로 DEMO_MODE=false 실행.
- 실제 Supabase URL·공개키·Auth 설정이 없어서 원격 실행, 앱 설치 및 양방향 Realtime 검증은 미실행.
- 이번에는 Dart·SQL을 변경하지 않아 Flutter/SQL 테스트 및 빌드 재실행은 하지 않음.

## 2026-10-19 실제 Supabase Cloud 검증

- Free / 서울 프로젝트 gyeot-demo 생성 확인. 세 마이그레이션 SQL Editor 실행 성공.
- 실제 Cloud와 PGlite에서 보안/상태 49개 검증 통과. 승인 안 된 익명 사용자의 데이터 접근 거부도 실제 웹에서 확인.
- 최종 Flutter 분석 No issues found, 기존 단위/위젯 18개 통과.
- Android emulator-5554에서 실제 Supabase를 사용한 integration_test/realtime_demo_test.dart **1개 통과**(56초).
- 실제 의료진 웹에서 금식 안내 저장 → 에뮬레이터의 patientAlerts→guidance 새 내용 확인 → 환자의 안내 확인 → 웹 ‘환자 안내 확인 완료’ 표시 확인.
- 웹 release 성공(46.4초), Cloud 환자 debug APK 성공(81.7초). 통합 테스트용 Android 빌드 성공(85.9초).
- 토큰은 메모리에만 보관, URL/공개키 로컬 설정은 Git 제외. 비밀번호·관리자 키를 읽거나 앱에 삽입하지 않음.
- [양방향 연동 웹 증거](cloud-realtime-web.png). 앱 테스트의 화면 캡처는 테스트 제거 시 기기 캐시와 함께 지워져 별도 이미지로 보존되지 않음. 테스트 통과 로그와 웹 수신 상태로 검증.
- 미실행: Cloudflare 외부 배포, Android 실물 기기, 네트워크 차단/복구 시나리오. 웹 새로고침·앱 재시작 후 새 익명 UUID는 관리자 재승인이 필요.
- 일반 Cloud patient APK 최종 재빌드 24.5초, 설치 성공. 에뮬레이터 첫 실행 종료 후 재실행·현재 기기 재승인했으며 PID 유지 확인. 종료 원인은 미확인, 장시간 안정성은 미검증(BUG-20261019-08).
- 최종 서버 확인: public 테이블 RLS 7개, Realtime publication 5개, 활성 시연 환자 1명·의료진 1명. SQL 조회 결과 확인.

## 2026-10-19 에뮬레이터 후속 복구 검증

- 원인 1: 기존 2GB Pixel_9a의 Android lowmemorykiller가 앱 PID를 반복 종료. 4GB cold boot는 QEMU가 응답 없음 상태가 되어 기존 기기를 중단하고 데이터는 보존.
- 환경 변경: 설치된 Medium_Phone_API_36.1 / software GPU / RAM 4GB로 전환. 유휴 Gradle daemon 정리. 원본 AVD 설정은 별도 작업 폴더에 백업. 부팅 완료와 실제 RAM 약 4GB 확인.
- 원인 2: 메모리 전용 익명 세션이 앱 화면 재생성 때 다른 UUID로 바뀌어 승인 프로필을 잃음. 실제 DB에서 새 환자 프로필 NULL을 확인.
- 수정: Android CLOUD_DEMO만 flutter_secure_storage 11.2.0(BSD-3-Clause, Android min SDK 24) 사용. Keystore 기반 기본 암호화 저장, 프로젝트/채널별 키 격리, 복원된 세션 재사용, 백업 제외. 웹/일반 로그인과 DB 권한은 유지.
- 분석 지적 0, Flutter 테스트 **19개 통과**. 저장소 재생성·키 격리·세션 삭제 검사 포함.
- APK 업데이트 및 앱 강제 종료/재시작 후 GYEOT_DEVICE_RESTORED=true 두 번, 실제 서버 조회에서 추가 환자 계정 0·기존 승인 1·환자 연결 1 확인.
- 새 Android 36.1에서 실제 웹의 새 금식 안내 → 앱 patientAlerts→guidance 렌더링 → 앱 확인 → 웹 반환까지 통합 시나리오 **재통과(30초)**. 보존된 같은 UUID로 실행돼 재승인 불필요.
- flutter drive --keep-app-running으로 앱/암호화 저장소를 제거하지 않고 검사. host screenshot callback으로 [실제 에뮬레이터 앱 화면](fixed-emulator-patient.png) 보존.
- 초기 host driver의 screenshot callback 인자 형식 오류는 현재 SDK의 optional args 형식으로 수정 후 재실행 통과. 제품 앱 동작 오류와 구분.
- Android APK 빌드(65.5초·진단 포함 40.1초), 웹 release 빌드(67.3초) 성공. 기존 CupertinoIcons 탐색 경고는 동일하며 실제 SVG/글꼴 렌더링 확인.
- 미실행: 실물 Android 기기, 장시간 안정성, 이전 Android 37 기기의 부팅 정지 원인 진단. DB를 바꾸지 않아 기존 SQL 49개는 이번에 재실행하지 않음.
- 최종 일반 main.dart APK 재빌드(34.6초)·업데이트 설치·정상 시작, 같은 암호화 세션 복원 확인. 테스트 앱/저장소를 제거하지 않아 추가 승인은 없었음.
- 최종 분석 No issues found, lib/test/integration_test/test_driver 19파일 포맷 0 changed.
- 새 에뮬레이터에서 앱 프로세스 유지 및 lowmemorykiller의 앱 종료 기록 없음 확인. 장시간 안정성 보장은 아님.

## 2026-10-19 Chrome 접속 오류 안내 보완

- 8342 HTTP 200 및 실제 Cloud에서 신규 staff 익명 계정 profiles NULL 확인.
- 웹은 미배정 익명 기기에 승인 안내·현재 UUID·재확인 버튼 표시. 비활성/다른 역할/통신 오류는 신규 승인 대기로 처리하지 않음.
- 최종 분석 0, Dart 포맷 20개 차이 없음, Flutter 테스트 19개 통과. Cloud staff 웹 릴리스 85.3초 성공.
- 별도 내장 브라우저 탭에서 승인 대기 실제 렌더링 확인: browser-device-pending.png. Chrome 자체는 제어 도구가 연결되지 않아 직접 확인 미실행. 사용자 연결 코드 응답 후 정확한 가상 기기 배정 필요. 새 APK는 미빌드/미설치.
- 사용자 제공 현재 Chrome UUID에만 가상 의료진 역할 및 case A 담당 배정 완료. 실제 Cloud에서 active/demo_staff=true 및 case A 관계 확인. 기존 patient/IAB 배정은 변경하지 않음. 증거 chrome-device-approved.png. Chrome 렌더링 확인은 사용자 응답 대기.
- 최종 사용자 확인: 같은 Chrome 창에서 ‘다시 확인’ 후 의료진 화면 정상 진입. 이번 Chrome→에뮬레이터의 새 변경 왕복 테스트는 별도로 미실행.

## 2026-10-19 시연 처음부터 시작 버튼

- UI: 의료진 왼쪽 메뉴에 버튼 및 내용 확인/취소 창 추가. 로컬 시연/서버 승인 demo_staff만 표시. 환자에게 버튼 없음.
- DB: 202610190002_restart_demo.sql 적용. 서버의 고정 가상 A·활성 승인 의료진·활성 담당 관계 검사, 행 잠금과 버전 충돌 검사. 기본 안내·준비 단계·15분 경계 기준 가상 일정 복원. 해당 환자의 알림·확인 기록만 비움. 계정·담당·다른 환자·내부 메모·감사 보존.
- Flutter 테스트 21개 통과, 최종 analyze 0, Dart format 22개 0 changed.
- 임베디드 PostgreSQL 전체 67개 검사(기존49 + 초기화18) 통과. 실제 Supabase Cloud 초기화18개 검사 통과 및 rollback 확인. 일반 역할·담당 철회·비활성·타 환자·null/중복/오래된 버전 거부, 성공 시 초기화/다른 환자/담당 보존·감사 추가 검증.
- 실제 웹 확인창 취소 시 기존 단계 유지. 실제 승인 웹 버튼 → Android 36.1/4GB에서 Realtime 초기화 통합 테스트 통과. 최종 가상 일정(입실→수술 종료→회진 순서) 반영 재검증 53초 통과. 초기화 전후 동일 환자 Auth ID·연결 유지, 안내 기본값·알림/확인 0 확인.
- 증거: restart-demo-confirm.png, restart-demo-web.png, restarted-emulator-patient.png.
- 일반 main.dart APK 최종 빌드 26.6초 성공, 업데이트 설치/재시작 뒤 암호화 세션 복원 true 및 PID 7999 확인. 테스트 앱은 일반 시연 앱으로 교체 완료.
- 사용자 제공 새 Chrome 코드만 배정해 최신 웹 진입 가능. Chrome 자체 자동화는 미연결이며 실제 버튼/Android 연동은 같은 빌드의 내장 브라우저에서 검증.
- 기존 미실행: 외부 Cloudflare 배포·실물 기기·장시간 안정성. 이번 초기화 요청의 완료 조건에는 포함하지 않음.
- 최종 Cloud 상태: stage preparing·version13·알림0·안내확인0·기존 환자 UUID 유지 확인. 최종 의료진 웹 릴리스 빌드62.5초 성공(기존 CupertinoIcons 폰트 참조 경고는 유지되며 이번 버튼의 SVG/Material 렌더링 정상 확인).

## 2026-10-19 웹 새로고침 승인 반복 제거

- CLOUD_DEMO 웹도 기존 SecureDemoStorage를 사용하도록 분기 확장. 설치된 flutter_secure_storage_web 2.1.1의 WebCrypto AES-GCM 구현을 로컬 소스에서 확인. 신규 의존성/DB 정책 변경 없음. 일반 로그인은 메모리 정책 유지, Android Keystore 저장 경로·세션 키 유지.
- Flutter 테스트21개 통과(저장 복원·프로젝트/채널 격리·삭제 검사 포함), analyze 지적0, format22개 차이 없음. 실제 Cloud staff 웹 릴리스82.7초 성공. 기존 CupertinoIcons 폰트 참조 경고는 유지, 실제 버튼·자산 렌더링 정상.
- 이전 메모리 웹의 세션은 옮길 저장 정보가 없어 사용자 Chrome 코드와 현재 검증 탭의 코드를 각각 확인해 최초1회 배정. 임의 신규 가입자를 자동 승인하지 않음.
- 승인 뒤 내장 브라우저에서 새로고침 및 같은 주소의 새 탭을 열어 승인 대기 없이 의료진 업무 화면 자동 복원 확인. 실제 Cloud 조회 신규 staff 계정0, 승인 기기2 유지. 토큰/키/브라우저 저장 내용은 조회·기록하지 않음. 증거 web-session-restored.png.
- 같은 브라우저 프로필 및 출처(프로토콜/호스트/포트) 기준이며 PC 하드웨어 식별은 아님. 로그아웃·사이트 데이터 삭제·다른 프로필/출처는 새 연결 필요. 웹 암호화 키와 암호문은 같은 출처 저장 공간에 존재하며 Android 하드웨어 키 보호와 동일한 보장은 아님.
- Chrome 직접 자동화는 미연결. 사용자 Chrome 새로고침 후 자동 연결 확인 요청 중. 실제 Chrome 종료/재시작·브라우저 간 탭의 로그아웃 전파·장시간 토큰 갱신은 별도 미실행. 이번 웹 전용 동작 수정으로 APK 재설치·DB 전체 SQL 검사는 반복하지 않음.
- 최종 사용자 확인: Chrome을 다시 새로고침한 뒤 ‘네, 바로 열려요’라고 답변. 반복 승인 없이 의료진 화면 자동 연결 확인 완료.

## 2026-10-19 주기적 화면 깜빡임 수정

- 원인: 30초 권한 재검증 및 Realtime 일반 갱신도 현재 데이터/역할을 비우고 전체 로딩을 표시해 웹·앱 본문을 다시 생성했음.
- 수정: 정상 갱신은 이전 승인 화면 유지 후 응답 전체 교체. 프로필/담당 이벤트는 즉시 무효화, 단절·조회 실패·계정 전환/로그아웃은 비우기 유지. 정상 연결 앱 복귀는 재구독 생략. DB 권한·30초 검사 유지.
- Flutter 전체25개 통과. 신규4개는 지연 응답 중 유지, 권한 무효화/늦은 성공 응답 거부, 실패 시 정보 숨김, 정상 복귀·단절 후 응답 차단 검증. 기존 http1.6.0을 테스트용 직접 의존성으로 선언한 것 외 버전/런타임 의존성 변경 없음.
- 실제 Android36.1/4GB에서 자동 갱신을 넘기는36초 관찰 통합 테스트43초 통과. notifications=1, blankStates=0, 승인 ID·연결 유지. 증거 stable-refresh-emulator.png. 일반 APK 교체 및 최종 분석 확인 중.
- 의료진 Cloud 웹 릴리스59.5초 성공. Chrome 사용자는 한 번 새로고침해 수정 적용(기존 암호화 세션으로 추가 승인 불필요).
- DB 변경이 없어 SQL 전체 검사 반복하지 않음. 네트워크/권한 실패는 가상 HTTP/Realtime로 검증했으며 실제 Cloud 권한 철회·오프라인 재현은 이번 턴 미실행. 외부 배포·실물 기기·장시간 안정성은 기존 미실행 유지.
- 최종 analyze 지적0, format24개0changed. 일반 main.dart APK60.3초 빌드 및 업데이트 설치/재시작 완료, 암호화 세션 복원true·PID18189 확인. 유휴 상태와 본 프로젝트 로그가 확인된 빌드 helper만 종료해 호스트 메모리 확보. 실제 의료진 웹 정상 렌더링·동일 승인 연결 유지 확인, stable-refresh-web.png 추가. Chrome 직접 자동화/프레임별 측정은 미실행이며 사용자가 새로고침하면 최신 코드 적용.

## 2026-10-19 Supabase 구현 PR 준비

- Flutter 3.41.6 / Dart 3.11.4에서 flutter pub get 성공. 잠금 파일 변경 없음.
- dart format --output=none --set-exit-if-changed lib test integration_test test_driver: 24개 파일, 변경 0.
- flutter analyze: No issues found. flutter test --reporter expanded: 25개 통과.
- 기존 미푸시 구현 커밋 12개에서 자격증명 문자열 검사 통과. config/demo.json은 Git 제외 확인. 개인 TreeTodo.md·로드맵·인계는 PR 제외.
- Supabase 프로젝트 생성 화면 이미지의 비밀번호 입력이 비어 있음을 육안 확인해 증거 자료에 포함: [프로젝트 준비 화면](supabase-project-ready.png).
- 이번 PR 준비에서는 실행 코드·DB 스키마를 변경하지 않음. Cloud SQL·실시간 시연·웹/APK 빌드는 기존 위 검증 기록을 참조하며 이번에 반복 실행하지 않음. 외부 배포·실물 기기·장시간 검증은 미실행 상태 유지.

## 2026-10-19 팀원 의료진 기기 추가 승인

- 기존 시연 연결을 교체하지 않는 관리자용 supabase/add_demo_staff_device.sql 추가. 기존 교체용 SQL은 용도를 명시하고 팀원 추가에 사용하지 않도록 구분.
- PGlite 0.5.10에서 실제 추가 승인 SQL을 실행: 신규 27개 검사 및 기존 보안/화면/승인/초기화 SQL 67개 통과.
- 검사 범위: 기존 환자·의료진 프로필/담당·환자 연결/버전/진행/알림/확인/메모/감사 보존, 두 팀원 추가·중복 실행·선택 기기 재활성화, 기존 및 신규 의료진 세 명의 RLS 조회·정상 단계 수정. 다른 환자 미배정, 환자 채널·일반 로그인·기존 비시연 프로필·없는 계정·미인증/일반 클라이언트·시연 환자 미구성 거부.
- node --check scripts/test-demo-staff-approval.mjs 통과. flutter analyze --no-pub 지적 0, flutter test --no-pub --reporter expanded 25개 통과.
- 테스트는 메모리 PostgreSQL을 사용하며 운영 서버를 변경하지 않습니다. 새 기기 UUID가 제공되지 않아 실제 팀원 승인·Cloud 재시연은 미실행. 스키마·RLS·Flutter 코드 변경이 없어 마이그레이션·웹/APK 재빌드는 하지 않았습니다.

SQL 회귀 검사를 재현하려면 Node.js와 PGlite 0.5.10이 필요합니다. 별도 테스트 폴더에 설치한 후 실행할 수 있으며 앱 의존성은 바뀌지 않습니다.

```powershell
npm install --prefix "$env:TEMP/gyeot-sql-test" --no-save @electric-sql/pglite@0.5.10
$env:PGLITE_MODULE_PATH = "$env:TEMP/gyeot-sql-test/node_modules/@electric-sql/pglite/dist/index.js"
node scripts/test-demo-staff-approval.mjs
Remove-Item Env:PGLITE_MODULE_PATH
```

## 2026-10-20 같은 가상 A의 여러 환자 시연 기기

- 202610200003_demo_patient_devices.sql 및 관리자 전용 add_demo_patient_device.sql 추가. 기존 주 환자·의료진 연결을 교체하지 않고 승인된 익명 환자 기기를 고정 가상 A에 연결. 기존 API 그대로 조회·공통 안내 확인, 감사 행위자 구분 및 철회 이벤트 구독.
- PGlite0.5.10: 기존 SQL67개·신규45개 검사 통과. 정상/중복/다중 승인, 타 환자·내부메모·의료진 쓰기·공개 승인 거부, 기기/프로필 철회·비익명계정 거부, 주환자/담당/버전 보존·공통 확인 기록 검사.
- 실제 Cloud 마이그레이션 및 사용자에게 직접 확인한 환자 기기2개 승인 완료. 주 환자 연결과 활성 의료진 담당56개 보존. 각 authenticated 역할로 같은 A 조회·다른 환자/메모 비공개·안내 확인 RPC 성공을 검증하고 검사 중 쓰기는 rollback.
- Flutter analyze 지적0, flutter test 전체28개 통과, Dart 포맷29개 변경0, Node 구문 검사 통과. 앱 UI/API계약은 유지. 새 배정 이벤트 구독 코드의 APK/웹 재빌드·설치와 팀원 실제 화면 직접 조작은 미실행. 현재 앱도 다시 확인으로 서버의 다중 기기 접근을 사용할 수 있음.
- 재현/승인/철회 안내: docs/demo-patient-devices.md. 실제 연결 코드·자격증명은 저장소에 추가하지 않음.

## 2026-10-20 통합 변경 PR 준비 재검증

- 수술실 가상 A~H 표시·선택 환자 상세·담당 의료진의 수술방 변경, 같은 A의 복수 환자 시연 기기, 일정 입력의 달력·24시간 직접 입력·시/분 선택을 현재 브랜치 변경으로 함께 검증.
- flutter pub get 성공, pubspec.yaml/lock 변경 없음. Dart 포맷29개 변경0, flutter analyze --no-pub 지적0, flutter test --no-pub --reporter expanded --timeout 45s 전체31개 통과.
- PGlite0.5.10: test-room-display.mjs의 기존SQL67개+수술실 데이터/방 변경 회귀 통과. test-demo-patient-devices.mjs의 기존SQL67개+복수기기45개 통과(기존67개는 두 러너에서 중복 실행).
- 새 일정 입력은 2030/20:30·달력·드롭다운 동기화, 잘못된 시간 거부 및 한국시간→UTC 날짜/연도 경계를 테스트. 기존 날짜 문자열 입력을 공통 SeoulDateTimeField로 교체하고 범위·서버 권한 검증 유지.
- 기존 Cloud 마이그레이션·방 변경의 웹↔Android 실시간 검사와 화면 증거는 docs/room-demo-data.md, 복수 기기 Cloud 권한 검사는 docs/demo-patient-devices.md에 기록. 이번 커밋 준비에서는 Cloud 데이터·승인을 추가 변경하거나 Android 앱을 재설치하지 않음.
- 실제 연결 설정·자격증명·실제 기기 코드·빌드 산출물·TreeTodo/개인 로드맵/인계 파일은 커밋 제외. 공유 대상의 민감 문자열·스크린샷·문서 링크·공통 규칙 SHA·공백 검사 수행.
- PR 준비용 Cloud 의료진 웹 릴리스 빌드 성공(118.2초, build/pr-check-web). 실행 중인 build/web을 덮어쓰지 않는 별도 출력 경로를 사용했고 외부 배포는 하지 않음. 기존 미사용 CupertinoIcons 글꼴 탐색 경고는 남아 있으며 컴파일 성공과 구분해 기록.
