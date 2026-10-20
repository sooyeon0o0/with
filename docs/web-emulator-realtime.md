# 웹 ↔ Android 에뮬레이터 실시간 시연

2026-10-19: Supabase Cloud Free / 서울 리전 `gyeot-demo`를 생성하고 실제 양방향 연동을 검증했습니다.
의료진 웹은 `http://127.0.0.1:8342/`, 환자 앱은 `Medium_Phone_API_36.1 / emulator-5554`입니다.

## 서버 설정

- `202610150001_demo.sql` → `202610180001_patient_screens.sql` → `202610190001_approved_demo_devices.sql` → `202610190002_restart_demo.sql` → `202610200001_room_display.sql` → `202610200002_change_care_room.sql` → `202610200003_demo_patient_devices.sql` 순서로 적용했습니다. 수술실 표시·방 변경·같은 A의 여러 환자 기기 지원까지 포함합니다.
- 세 SQL 검사 파일의 권한·상태 검사 49개가 실제 Cloud와 PGlite에서 통과했습니다.
- `care_cases`, `patient_receipts`, `care_assignments`, `profiles`, `patient_alerts`가 Realtime publication에 포함됩니다.
- URL·publishable key는 Git에서 제외한 `config/demo.json`에 저장했습니다. DB 비밀번호·service_role/secret 키는 앱·문서에 넣지 않았습니다.

## 로그인 입력 없는 시연

이메일·비밀번호를 앱에 넣는 대신 Supabase 익명 Auth를 사용합니다.
익명 사용자 생성만으로는 프로필·담당 관계가 없어 정보를 읽거나 변경할 수 없습니다.
최초 환자·의료진 한 쌍을 구성하거나 기존 기기를 교체할 때만 관리자가 현재 실행 기기 UUID 두 개를 확인해 `supabase/approve_demo_devices.sql`을 실행합니다. 기존 연결에 팀원 의료진 웹을 추가할 때는 아래의 **팀원 기기 추가 승인**을 따릅니다.
`demo_channel` 메타데이터는 기기를 구별하는 참고값이며 권한 근거가 아닙니다. 모르는 기기를 승인하면 안 됩니다.
의료진의 `demo_staff` 플래그와 담당 관계는 서버 관리자만 배정하며, 통합 단계 변경은 고정된 가상 환자 A에만 허용됩니다.
그 외 환자·기존 간호사·의사 계정의 권한과 정상 단계 순서·버전 충돌 검사는 유지됩니다.

Cloud 시연은 Android Keystore 또는 웹 WebCrypto AES-GCM 암호화 저장소에 세션을 보관하고 다시 실행할 때 복원합니다. 비밀번호·토큰을 평문 환경설정이나 빌드에 넣지 않습니다.
**앱 재실행과 같은 브라우저 프로필/주소에서의 웹 새로고침·새 탭은 기기 승인을 유지합니다. 로그아웃·앱/사이트 데이터 삭제·다른 브라우저 프로필/주소는 새 기기 연결이 필요합니다.**
웹은 HTTPS 또는 신뢰되는 localhost/127.0.0.1의 보안 컨텍스트에서 동작합니다. 웹 키·암호문은 같은 출처의 브라우저 저장 공간에 있으며 Android 하드웨어 키 저장소와 동등한 보호를 제공하는 것은 아닙니다. 시연 데이터만 사용합니다.
최초 구성·교체용 `approve_demo_devices.sql`은 이전 시연 프로필·담당 관계를 비활성화하고 기록은 보존합니다. 팀원 추가용 `add_demo_staff_device.sql`은 기존 연결을 비활성화하지 않습니다.

## 팀원 기기 추가 승인 — 기존 연결 유지

1. 팀원은 같은 Supabase URL·publishable key를 로컬 `config/demo.json`에 설정하고 `./scripts/run-realtime-demo.ps1 -Target web -AnonymousDemo`로 실행합니다. 브라우저에서 `http://127.0.0.1:8342/`를 열고 승인 대기 화면의 연결 코드를 관리자에게 전달합니다.
2. 관리자는 팀원에게 직접 받은 코드인지 확인하고, [팀원 추가 SQL](../supabase/add_demo_staff_device.sql)을 Supabase SQL Editor에 복사합니다. `STAFF_DEVICE_UUID` 한 곳만 해당 코드로 바꿔 실행합니다. 환자 기기 코드는 필요 없습니다. 실제 코드를 저장소에 커밋하지 않습니다.
3. 팀원은 **다시 확인**을 누릅니다. 다음 팀원은 각자 자신의 코드로 같은 절차를 반복합니다. 같은 코드로 다시 실행해도 중복 배정되지 않습니다.

이 SQL은 선택한 익명 의료진 기기에만 가상 A의 시연 의료진 프로필·담당 관계를 추가하거나 재활성화합니다. 기존 환자·의료진·다른 팀원의 승인, 환자 연결·진행 상태·버전·안내·알림·확인·내부 메모는 유지합니다. 환자 기기·일반 로그인 계정·기존 비시연 프로필은 추가 대상으로 거부합니다. 역할 metadata만으로 자동 승인하지 않으며 공개 RPC를 추가하지 않습니다.

여러 의료진이 같은 가상 A를 수정하므로 변경·시연 초기화는 서로의 화면에 반영됩니다. 동시 수정의 오래된 버전은 기존 서버 검사로 거부됩니다. 위 절차는 의료진 웹용입니다. 여러 환자 에뮬레이터가 같은 A를 보려면 [환자 시연 기기 추가 승인](demo-patient-devices.md)을 따릅니다. 환자 코드로 의료진 추가 SQL을 실행하지 않습니다.

팀원 접근을 종료할 때 관리자는 해당 UUID의 `profiles.active`와 가상 A의 `care_assignments.active`를 `false`로 바꿉니다. 서버 접근은 즉시 거부되며 연결된 화면은 기존 권한 이벤트·재검증에서 갱신됩니다. 다른 기기의 행은 수정하지 않습니다.

## 재실행

Medium_Phone_API_36.1을 메모리 4GB로 실행합니다. 기존 2GB Pixel_9a(Android 37)는 메모리 부족으로 앱을 반복 종료했고 4GB cold boot도 응답이 멈춰 교체했습니다. 기존 AVD 데이터는 삭제하지 않았습니다. 터미널 두 개에서 각각 실행합니다. 실행 중인 동일 포트가 있으면 중복 실행하지 않습니다.

```powershell
.\scripts\run-realtime-demo.ps1 -Target web -AnonymousDemo
```

```powershell
.\scripts\run-realtime-demo.ps1 -Target app -DeviceId emulator-5554 -AnonymousDemo
```

SQL Editor에서 최근 익명 기기를 확인하되 실행 기기와 일치하는 UUID만 승인합니다.

```sql
select id, raw_user_meta_data->>'demo_channel' as channel, created_at
from auth.users where is_anonymous order by created_at desc limit 5;
```

최초 구성·기기 교체 때만 위에서 확인한 UUID를 교체용 승인 파일의 두 자리표시자에 넣습니다. 기존 연결을 유지하는 팀원 추가에는 `add_demo_staff_device.sql`과 팀원이 전달한 의료진 코드 하나만 사용합니다. 이 관리 작업을 클라이언트 RPC나 공개 API로 노출하지 않습니다.
기존 이메일 Auth 모드는 `-AnonymousDemo` 없이 사용합니다.

## 실제 통합 검증

Android에서 `integration_test/realtime_demo_test.dart`를 실행하고, 관리자가 출력된 환자 기기를 승인합니다.
`DEMO_PATIENT_READY_FOR_WEB_UPDATE` 출력 후 의료진 웹에서 금식 안내를 아래 문구로 저장합니다.

`실시간 연결 검증 완료 · 가상 금식 안내`

테스트는 에뮬레이터의 Realtime 연결·새 안내·알림 이동·실제 화면 렌더링을 확인하고 앱의 ‘안내를 확인했어요’를 누릅니다.
웹의 ‘환자 안내 확인 완료’까지 확인했습니다. 2026-10-19 실제 Android 통합 테스트 1개 통과(실행 56초).
통합 테스트 앱은 종료 시 제거되므로 끝난 뒤 일반 patient APK를 다시 설치하고 새 환자 기기를 승인합니다.

```powershell
flutter test integration_test/realtime_demo_test.dart -d emulator-5554 --dart-define=DEMO_MODE=false --dart-define=CLOUD_DEMO=true --dart-define=APP_CHANNEL=patient --dart-define-from-file=config/demo.json
```

두 기기는 같은 Supabase HTTPS/WSS 서버에 직접 접속합니다. PC 메모리·에뮬레이터의 로컬 DB를 공유하는 방식이 아닙니다.
외부 웹 배포와 실제 스마트폰 설치·오프라인/재연결 수동 시나리오는 이번 실제 시연 검증과 별개입니다.

일반 시연 APK를 다시 만들 때는 아래 명령을 사용합니다. 새 앱 세션을 시작한 뒤 기기 재승인이 필요합니다.

```powershell
.\scripts\build-demo.ps1 -Channel patient -Target apk -AnonymousDemo
```

## 2026-10-19 수정 후 시연

Android는 이제 세션을 암호화 보관하므로 일반적인 앱 재실행마다 기기 승인을 반복할 필요가 없습니다.
처음 설치·로그아웃·앱 데이터 삭제·다른 AVD를 사용하면 최초 승인이 필요합니다. 웹도 이제 암호화 세션을 복원해 같은 브라우저/주소의 새로고침에서 재승인을 요구하지 않습니다.

권장 에뮬레이터 실행:

```powershell
emulator -avd Medium_Phone_API_36.1 -memory 4096 -no-snapshot-load -no-snapshot-save
```

최신 재검증은 `flutter drive --keep-app-running`과 `test_driver/realtime_driver.dart`를 사용합니다.
REALTIME_MARKER를 새 문구로 지정하고 준비 로그 뒤 웹에서 같은 문구를 저장하면 새 Realtime 이벤트를 검증할 수 있습니다.
실제 앱 화면은 `docs/fixed-emulator-patient.png`에 저장됩니다. 종료 후 일반 main.dart APK로 업데이트 설치해 세션을 유지합니다.

## Chrome에서 ‘정보를 불러오지 못했습니다’가 나올 때

같은 PC의 `http://127.0.0.1:8342/`가 열리지만 오류가 나오면 브라우저별 시연 기기 승인을 확인합니다. Codex 내장 브라우저에서 승인한 계정은 Chrome에 공유되지 않습니다.

최신 웹은 미배정 익명 계정에 ‘이 시연 기기의 연결 승인이 필요합니다’와 연결 코드(현재 사용자 UUID)를 표시합니다. 이 코드는 비밀번호나 토큰이 아닙니다. 사용자가 자신의 Chrome에 표시된 코드를 전달한 뒤 관리자가 해당 UUID의 역할·가상 환자 담당 관계를 배정합니다. 가입 시각이나 demo_channel 값만으로 알 수 없는 계정을 자동 승인하지 않습니다.

승인 후 ‘다시 확인’을 누르면 같은 세션으로 재조회합니다. 같은 브라우저 프로필/주소에서 새로고침하거나 새 탭을 열어도 저장된 세션을 복원합니다. 비활성 계정·다른 역할·통신 실패를 신규 기기 승인 대기로 표시하지 않습니다. Android 앱의 암호화 세션 복원 정책은 그대로입니다.

## 시연 처음부터 시작

의료진 웹 왼쪽 메뉴의 **시연 처음부터 시작 → 처음부터 시작**을 누릅니다. ‘취소’는 데이터를 변경하지 않습니다. 승인된 시연 의료진에게만 표시되며 서버도 같은 권한·담당 관계와 고정 가상 환자 A를 검사합니다.

초기화 내용:
- 준비 단계, 기본 공개 안내·금식/복약/면담 안내 복원
- 다음 15분 경계 시각을 기준으로 입실 +1시간~1시간30분, 수술 종료 +2시간~2시간30분, 회진 +3시간~3시간30분의 **가상 일정** 설정. 의료적 예측/기준이 아님
- 해당 가상 환자의 앱 내 알림·안내 확인 기록 비우기

계정·기기 승인·환자 연결·내부 메모·감사 기록은 유지합니다. 가상 환자 A의 버전을 증가시켜 이전 시연 화면의 저장·안내 확인·중복 초기화를 거부합니다. 다른 환자는 바뀌지 않습니다. 원격 상태 변경은 기존 care_cases Realtime 구독으로 환자 앱에도 반영됩니다.

추가 서버 마이그레이션: `supabase/migrations/202610190002_restart_demo.sql`. 실제 gyeot-demo Cloud에는 적용했습니다. `supabase/tests/restart_demo.sql`은 트랜잭션 롤백으로 복원되는 18개 권한/상태 검사입니다. 첫 적용 전에는 운영 데이터가 아닌 전용 가상 시연 프로젝트인지 확인합니다.

반복 시연은 이 버튼을 사용합니다. 브라우저 자체 새로고침은 진행을 초기화하지 않으며 같은 승인 세션을 복원합니다.

Android 실제 검증은 `integration_test/restart_demo_test.dart`를 `flutter drive --keep-app-running`으로 실행하고 `DEMO_PATIENT_READY_FOR_RESTART` 이후 웹 버튼을 누릅니다. 기존 `test_driver/realtime_driver.dart`를 사용하며 결과 화면은 `docs/restarted-emulator-patient.png`에 저장합니다. 종료 후 일반 main.dart APK를 업데이트 설치해 테스트 앱을 교체합니다.

## 자동 갱신과 화면 표시

권한 재검증은 30초마다 계속 수행합니다. 정상 연결의 일반 재조회·Realtime 데이터 변경은 현재 승인 화면을 유지하고 새 결과를 모아서 교체합니다. 최초 조회만 전체 로딩을 표시합니다.

프로필·담당 관계 변경 이벤트, 연결 끊김, 재검증 실패, 로그아웃·계정 전환은 기존 화면 정보를 비웁니다. 오래된 비동기 응답은 세대/현재 계정 검사를 통과하지 못하면 표시하지 않습니다. 연결된 상태의 앱 복귀는 구독을 새로 만들지 않고 데이터만 재조회합니다.

실제 Android 주기 검증: `integration_test/background_refresh_test.dart`를 기존 `test_driver/realtime_driver.dart`와 `flutter drive --keep-app-running`으로 실행합니다. 36초 관찰 중 주기 갱신이 실제 완료됐는지와 빈 화면/전체 로딩 상태가 발생하지 않았는지를 함께 검사합니다. 결과 화면은 `docs/stable-refresh-emulator.png`입니다.
