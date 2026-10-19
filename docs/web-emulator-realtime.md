# 웹 ↔ Android 에뮬레이터 실시간 시연

2026-10-19: Supabase Cloud Free / 서울 리전 `gyeot-demo`를 생성하고 실제 양방향 연동을 검증했습니다.
의료진 웹은 `http://127.0.0.1:8342/`, 환자 앱은 `Pixel_9a / emulator-5554`입니다.

## 서버 설정

- `202610150001_demo.sql` → `202610180001_patient_screens.sql` → `202610190001_approved_demo_devices.sql` 순서로 적용했습니다.
- 세 SQL 검사 파일의 권한·상태 검사 49개가 실제 Cloud와 PGlite에서 통과했습니다.
- `care_cases`, `patient_receipts`, `care_assignments`, `profiles`, `patient_alerts`가 Realtime publication에 포함됩니다.
- URL·publishable key는 Git에서 제외한 `config/demo.json`에 저장했습니다. DB 비밀번호·service_role/secret 키는 앱·문서에 넣지 않았습니다.

## 로그인 입력 없는 시연

이메일·비밀번호를 앱에 넣는 대신 Supabase 익명 Auth를 사용합니다.
익명 사용자 생성만으로는 프로필·담당 관계가 없어 정보를 읽거나 변경할 수 없습니다.
관리자가 현재 실행 기기 UUID 두 개를 확인해 `supabase/approve_demo_devices.sql`의 자리표시자를 교체하고 SQL Editor에서 실행합니다.
`demo_channel` 메타데이터는 기기를 구별하는 참고값이며 권한 근거가 아닙니다. 모르는 기기를 승인하면 안 됩니다.
의료진의 `demo_staff` 플래그와 담당 관계는 서버 관리자만 배정하며, 통합 단계 변경은 고정된 가상 환자 A에만 허용됩니다.
그 외 환자·기존 간호사·의사 계정의 권한과 정상 단계 순서·버전 충돌 검사는 유지됩니다.

토큰은 메모리에만 있고 디스크·빌드 설정에 저장하지 않습니다.
**웹 새로고침, 앱 종료 후 재실행, PC 재부팅 시 새 익명 기기가 만들어지므로 재승인이 필요합니다.**
재승인 SQL은 이전 시연 프로필·담당 관계를 비활성화하고 기록은 보존합니다.

## 재실행

에뮬레이터를 켜고 터미널 두 개에서 각각 실행합니다. 실행 중인 동일 포트가 있으면 중복 실행하지 않습니다.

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

위에서 확인한 UUID를 승인 파일의 두 자리표시자에 넣어 실행합니다. 이 관리 작업을 클라이언트 RPC나 공개 API로 노출하지 않습니다.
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
