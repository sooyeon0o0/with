# Supabase 연결과 월 0원 시연 배포

## 1. 필요한 사용자 정보와 설정

초기 작성 시에는 Supabase 계정·프로젝트 설정이 없었습니다. **2026-10-19 Supabase Free 서울 서버 구축과 두 기기 실시간 검증을 완료**했으며 최신 실행은 [웹/에뮬레이터 안내](web-emulator-realtime.md)를 따릅니다. Cloudflare 외부 배포는 아직 미실행입니다.
아래 절차는 새 프로젝트를 다시 구성하는 경우의 안내입니다. 기존 프로젝트에 생성 SQL을 중복 실행하지 마세요.
비밀키나 비밀번호를 채팅에 보내지 말고 각 서비스 관리 화면에서 직접 설정하세요.

Supabase Dashboard에서 **가상 데이터만 사용할 Free 프로젝트**를 만드세요.
조직도 Free인지 확인하고 DB 비밀번호는 비밀번호 관리 도구에 보관하세요.
Project URL과 API Keys의 **publishable key (`sb_publishable_...`)**가 앱 빌드에 필요한 두 값입니다.
프로젝트 ref는 URL의 호스트 부분으로 확인할 수 있습니다.
키는 공개되므로 실제 접근 제어는 RLS·인가 RPC가 담당합니다.
service_role·`sb_secret_...`·DB 비밀번호는 프런트엔드와 빌드 환경에 넣지 마세요.

## 2. DB와 가상 계정

1. SQL Editor에서 `supabase/migrations/`의 `202610150001_demo.sql` → `202610180001_patient_screens.sql` → `202610190001_approved_demo_devices.sql` → `202610190002_restart_demo.sql` → `202610200001_room_display.sql` → `202610200002_change_care_room.sql` → `202610200003_demo_patient_devices.sql`을 순서대로 **한 번씩** 실행합니다.
   기존 같은 이름의 테이블이 있는 프로젝트에 덮어씌우지 말고 전용 프로젝트를 사용하세요.
   현재 gyeot-demo에는 위 파일들이 적용되어 있습니다. 새 프로젝트의 A~H 수술실 시연 데이터가 필요하면 [수술실 가상 데이터 안내](room-demo-data.md)를 확인한 뒤 `supabase/seed_room_display.sql`을 명시적으로 실행합니다. 이 SQL은 표시·단계를 시연 초기값으로 바꾸므로 진행 중 서버에서 자동 실행하지 않습니다. 같은 A를 보는 추가 환자 기기는 [기기 추가 안내](demo-patient-devices.md)를 따릅니다.
2. Authentication → Users → Add user/Create user에서 아래 다섯 계정을 만듭니다.
   이메일 확인은 관리자 생성 시 완료 처리하고, 각 계정에 서로 다른 비밀번호를 직접 정하세요.
   `example.test` 주소는 가상이므로 실제 확인 메일을 기다리는 가입 방식은 쓰지 않습니다.
3. 시연용 계정 생성 후 Auth 설정에서 신규 사용자 가입을 끕니다. 공개 회원가입 UI도 없습니다.
4. `supabase/seed_demo.sql`을 실행합니다. 반복 실행은 기존 데이터와 진행 상태를 덮어쓰지 않습니다.
5. Database → Publications/Replication에서 `supabase_realtime`에
   care_cases·patient_receipts·care_assignments·profiles·patient_alerts가 포함됐는지 확인합니다.
   마이그레이션에서 등록하며 staff_notes·audit_events는 등록하지 않습니다.
6. SQL Editor에서 `supabase/tests/`의 `security.sql`, `patient_screens.sql`, `approved_demo_devices.sql`, `restart_demo.sql`을 각각 실행합니다. 오류 없이 마지막 rollback까지 도달해야 합니다.
   테스트는 별도 가상 UUID만 사용하며 변경을 남기지 않습니다.

| 이메일 | 서버 역할·배정 |
|---|---|
| patient-a@example.test | 가상환자 A 본인 |
| patient-b@example.test | 가상환자 B 본인, A 조회 불가 |
| nurse@example.test | 간호사, A 담당 |
| doctor@example.test | 의사, A 담당 |
| outsider@example.test | 의사, 배정 없음 |

프로필·배정 변경은 관리자의 Table Editor/SQL Editor에서만 합니다.
담당 해제는 care_assignments.active=false, 계정 중지는 profiles.active=false입니다.
Auth URL Configuration의 Site URL은 최종 환자 웹 또는 의료진 웹 HTTPS 주소로 설정합니다.
현재 password 로그인은 OAuth callback이 필요하지 않습니다. 향후 복구·OAuth 도입 시 정확한 redirect URL을 추가하세요.
비밀번호 전달은 팀의 별도 비공개 수단을 사용하세요.

## 3. 로컬 연결

프로젝트 루트에서 실행합니다.

```powershell
Copy-Item config/demo.example.json config/demo.json
```

`config/demo.json`의 URL·publishable key를 교체합니다. APP_CHANNEL은 실행 인자가 우선합니다.
이 파일은 Git에서 제외되며 예제만 공유합니다.

```powershell
flutter pub get
flutter run -d chrome --dart-define=DEMO_MODE=false --dart-define-from-file=config/demo.json --dart-define=APP_CHANNEL=staff
flutter devices
flutter run -d <ANDROID_DEVICE_ID> --dart-define=DEMO_MODE=false --dart-define-from-file=config/demo.json --dart-define=APP_CHANNEL=patient
```

스마트폰과 PC는 각자 인터넷에 연결하면 됩니다. 같은 Wi-Fi나 개발 PC의 로컬 주소가 필요하지 않습니다.
일반 이메일 로그인은 메모리 세션입니다. `CLOUD_DEMO` 익명 시연은 암호화 세션을 복원합니다. 기존 시연 연결에 팀원 의료진 웹을 추가할 때는 [추가 승인 절차](web-emulator-realtime.md#팀원-기기-추가-승인--기존-연결-유지)를 따릅니다. 최초 구성·기기 교체용 SQL을 팀원 추가에 사용하지 않습니다.

## 4. Cloudflare Pages — 의료진 웹

```powershell
./scripts/build-demo.ps1 -Channel staff -Target web
```

Cloudflare 로그인 → Workers & Pages → Create application → Pages → Direct Upload 경로에서
프로젝트를 만들고 **`dist/staff-web` 내부 파일 전체**를 업로드합니다.
index.html이 배포 루트에 있어야 하며 Flutter 소스나 config 폴더를 올리지 않습니다.
Pages의 기본 `*.pages.dev` 주소를 사용하면 별도 도메인을 구입하지 않아도 됩니다.
계정 UI의 명칭은 바뀔 수 있으므로 Pages의 Direct Upload를 선택하세요.
Direct Upload로 만든 프로젝트는 추후 Git 통합으로 전환이 제한되므로 첫 시연은 수동 업로드를 기준으로 합니다.

키가 빌드에 포함돼야 하므로 업로드 후 Pages 환경변수만 바꿔서는 기존 번들이 변경되지 않습니다.
설정을 바꿨다면 로컬 재빌드 → 새 업로드가 필요합니다.
배포 후 HTTPS 주소에서 로그인·새로고침·다시 연결을 확인합니다.
이 빌드는 오프라인 서비스 워커를 사용하지 않으며 환자 정보를 오프라인 제공하지 않습니다.
스크립트는 Pages의 파일당 25 MiB 한도를 확인합니다.

## 5. 환자용 무료 배포

**Android 시연용 직접 설치 APK**:

```powershell
./scripts/build-demo.ps1 -Channel patient -Target apk
```

`dist/gyeot-patient-demo.apk`를 USB·팀의 비공개 파일 공유로 전달합니다.
Android에서 해당 공유 앱/파일 관리자의 ‘이 출처의 앱 설치’ 허용 후 설치합니다.
공유기나 공인 IP·서버는 필요하지 않습니다.
이는 디버그 서명 시연 APK이며 Play 스토어 배포·정식 릴리스 서명 검증과 다릅니다.
기존 `com.example.gyeot` application ID와 디버그 서명은 유지했습니다.
정식 배포 시 팀 고유 ID·서명키·개인정보 고지 등을 별도 준비하세요. 서명키는 저장소 밖에서 보관합니다.

**iPhone 또는 설치를 피하고 싶은 팀원**:

```powershell
./scripts/build-demo.ps1 -Channel patient -Target web
```

`dist/patient-web`을 **별도 Pages 프로젝트**에 올리고 모바일 Safari/Chrome에서 접속합니다.
지원되는 브라우저의 홈 화면 추가/바로가기를 쓸 수 있지만 오프라인 앱은 아닙니다.
Windows 환경에서 iOS 네이티브 앱 서명·App Store 제출은 준비하지 않았습니다.
첫 시연은 Android APK 또는 환자용 모바일 웹이면 앱스토어 계정 비용 없이 공유할 수 있습니다.

## 6. 두 기기 시연과 거부 검증

1. PC 의료진 웹: nurse 계정. Android/모바일 웹: patient-a 계정.
2. nurse가 A의 준비→이동→대기→입실을 확인창을 거쳐 변경. 환자 화면의 단계가 갱신되는지 확인.
3. PC에서 doctor로 다시 로그인. 마취→수술→회복 변경, 예상시간 +10분·환자 안내 저장.
4. 환자 앱의 새 안내 확인 → 의료진 웹에서 ‘환자 안내 확인 완료’ 확인.
5. doctor가 안내를 다시 변경하면 이전 확인이 새 버전 확인으로 간주되지 않는지 확인.
6. patient-b로 로그인해서 A의 일정·내부 메모가 보이지 않는지 확인.
7. outsider로 로그인해서 담당 목록이 비어 있는지 확인.
8. 두 PC에서 같은 버전을 열고 동시에 저장해 두 번째 변경이 충돌로 거부되는지 확인.
9. 담당 배정 active=false로 전환 후 화면 제거·쓰기 거부 확인. 이벤트 누락 시 30초 재검증 또는 다시 연결.
10. 네트워크 단절·앱 복귀·로그아웃 후 이전 데이터 숨김과 재로그인 확인.

승인된 Cloud 시연 의료진은 왼쪽 메뉴의 **시연 처음부터 시작** 버튼으로 가상 A를 초기화합니다.
`202610190002_restart_demo.sql`을 먼저 적용해야 하며, 일반 doctor/nurse 계정에는 버튼/실행 권한이 없습니다.
확인창에서 진행하면 준비 단계·새 가상 일정·기본 안내를 복원하고 알림·안내 확인 기록을 비웁니다.
계정·담당 관계·내부 메모·감사 기록은 보존하고 **version=version+1**로 과거 요청을 거부합니다.

## 7. 무료 한도와 운영

2026-10-15 공식 가격표 기준 Supabase Free는 DB 500 MB, 월 활성 사용자 50,000명,
egress 5 GB, Realtime 동시 연결 200개·월 메시지 200만 개를 포함합니다.
비활성 1주 후 일시중지될 수 있고 활성 무료 프로젝트는 2개로 제한됩니다.
교수님 시연 전날 Dashboard에서 프로젝트가 활성인지 확인하고 실제 로그인·양방향 변경을 한 번 검증하세요.
무료 한도 초과·정책 변경 시 중단될 수 있으므로 사용량을 확인하고 자동 유료 업그레이드는 하지 않습니다.
Cloudflare Pages Free 빌드는 월 500회, 파일당 25 MiB 제한입니다.
상시 가동·복구 SLA를 가정하지 않는 소규모 가상 데이터 시연 구성입니다.

공식 근거: [Supabase 요금](https://supabase.com/pricing),
[Pages Direct Upload](https://developers.cloudflare.com/pages/get-started/direct-upload/),
[Pages 한도](https://developers.cloudflare.com/pages/platform/limits/).
