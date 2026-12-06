# 곁 — 수술·입원 동행 앱

> 수술과 입원 과정에서 환자와 보호자가 궁금해하는 정보를, 간호사가 작성한 그대로 실시간으로 전달하는 서비스입니다.
> 졸업 프로젝트 · 2인 팀 · 2026.09 ~ 개발 중

<p>
  <img src="docs/room-change-web.png" width="58%" alt="의료진 웹: 수술실 현황과 수술방 변경" />
  <img src="docs/room-change-patient.png" width="28%" alt="환자 앱: 변경된 수술방 안내" />
</p>

> 오른쪽 환자 앱 화면은 초기 UI/UX 버전입니다. 현재 디자인은 [FIGMA.md](FIGMA.md)에서 확인할 수 있습니다.

## 무엇을 하나요

| 시점 | 환자 앱에서 보는 정보 |
|---|---|
| 수술 전 | 금식 시작 시간, 물 섭취 여부, 환자·보호자 대기실 위치, 마취 전 이동 장소 |
| 수술 당일 | 현재 진행 단계, 예상 종료 시간, 입실 지연 안내, 배정된 수술방 |
| 수술 후 입원 | 회진 시간, 복약 안내, 면담 일정 |

- 정보는 모두 **간호사가 의료진 웹에서 직접 작성**하고, 수정하면 환자 앱에 바로 반영되며 알림이 갑니다.
- 아직 작성되지 않은 항목은 추측하지 않고 `간호사 확인 중`으로 표시합니다.
- 진행 단계: 준비 → 이동 → 대기 → 입실 → 마취 준비 → 수술 중 → 회복 → 병실 복귀 → 입원 중 → 퇴원 (입원·퇴원 단계는 개발 중)

## 구조

```mermaid
flowchart LR
  Staff["의료진 웹<br/>(Flutter Web)"] -- "RPC로 수정 요청" --> DB
  DB[("Supabase<br/>PostgreSQL · RLS · RPC")] -- "Realtime 구독" --> Patient["환자 앱<br/>(Flutter Android)"]
  DB -- "Realtime 구독" --> Staff
```

- **Flutter** 하나의 코드베이스로 환자 앱과 의료진 웹을 빌드합니다 (`APP_CHANNEL=patient | staff`).
- **Supabase**: Auth, PostgreSQL, Realtime을 사용합니다. 데이터 변경은 클라이언트가 테이블을 직접 수정하지 않고, 권한과 상태를 검사하는 **RPC(서버 함수)** 를 거칩니다.
- **RLS**로 환자는 자기 정보만, 의료진은 담당 환자만 볼 수 있게 했고, 의료진 내부 메모와 환자 공개 정보를 분리했습니다.
- 모든 데이터는 **가상 환자**입니다.

## 제 역할과 개발 방식

- 2인 팀에서 **기획, 화면, Supabase DB 연동까지 개발 전반**을 맡고 있습니다.
- 구현은 **AI 코딩 도구와 함께** 진행했습니다. 무엇을 만들지 정하고, 결과가 규칙에 맞는지 검증하고, PR로 정리하는 일은 제가 맡았습니다.
- 작업 규칙과 버그 기록은 [`AGENTS.md`](AGENTS.md)에 정리해 사람과 AI가 같은 기준으로 작업하도록 했습니다.

## 살펴볼 만한 작업

| PR | 내용 | 핵심 |
|---|---|---|
| [#9 입실 이후 수술방 변경 제한](https://github.com/sooyeon0o0/with/pull/9) | 입실한 환자의 수술방이 바뀌는 문제 수정 | 버튼만 막지 않고 **서버 함수에서 행을 잠근 뒤 단계를 검사**해, 구버전 앱이나 동시 요청도 차단 |
| [#10 RPC 충돌 요청 출처 진단](https://github.com/sooyeon0o0/with/pull/10) | 버전 충돌(SQLSTATE 40001)이 반복되는 원인 추적 | 충돌 시 요청 계정·버전·클라이언트 종류를 서버 로그에 기록 |
| [#7 수술실 배치·일정 입력](https://github.com/sooyeon0o0/with/pull/7) | 수술방 배치와 일정 입력, 여러 환자 기기 연동 | 담당 의료진·개설된 방·현재 버전을 RPC에서 검사 |
| [#6 팀원 기기 추가 승인](https://github.com/sooyeon0o0/with/pull/6) | 팀원 시연 기기를 추가할 때 기존 연결이 끊기던 문제 | 기존 연결을 유지하고 한 기기만 추가 승인 |

## 검증

- Flutter 위젯·단위 테스트와 통합 테스트(`test/`, `integration_test/`)
- SQL 보안 검사(`supabase/tests/`): 환자·간호사·의사·외부인 계정으로 허용과 거부를 확인하고, 모든 변경은 롤백합니다.
- 검증 결과와 한계는 [`docs/verification.md`](docs/verification.md)에 실행 여부를 구분해 기록했습니다.

## 다음 계획

- 입원·퇴원 단계 Cloud 반영
- 환자가 안내를 **실제로 읽었는지** 의료진이 확인하는 기능 (안내 버전 기준으로 읽음 여부 기록)

---

# 실행 방법 — Supabase Cloud 시연 구현

Flutter 환자 앱 ↔ Flutter 의료진 웹 ↔ Supabase Auth / PostgreSQL / Realtime.
가상 환자만 사용하며 Docker·별도 유료 서버는 필요하지 않습니다.

## 시작

2026-10-19 확정 디자인은 [10-18 UI](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=0-1)의 앱·웹입니다. 현재 화면 링크와 이전 디자인 이력은 [FIGMA.md](FIGMA.md)를 확인하세요.

**[10/18 UI 실행 화면·의료진 웹 ↔ 환자 앱 연결](docs/figma-1018-integration.md)**을 구현했습니다. 공통 규칙은 [AGENTS.md](AGENTS.md), 제품 기획은 [수술-입원-동행앱-기획서.md](수술-입원-동행앱-기획서.md)를 따릅니다.

1. [구조 분석·구현 범위](docs/supabase-implementation.md)를 확인합니다.
2. [Supabase 설정·무료 배포 절차](docs/demo-deployment.md)에 따라 가상 계정과 DB를 준비합니다.
3. `config/demo.example.json`을 `config/demo.json`으로 복사하고 **프로젝트 URL·publishable key**만 입력합니다.
4. `flutter pub get` 후 실행합니다.

```powershell
# 환자용 앱 / 연결된 Android 기기
flutter run --dart-define=DEMO_MODE=false --dart-define-from-file=config/demo.json --dart-define=APP_CHANNEL=patient
# 의료진용 웹
flutter run -d chrome --dart-define=DEMO_MODE=false --dart-define-from-file=config/demo.json --dart-define=APP_CHANNEL=staff
# 의료진 웹 업로드 폴더 / 환자용 APK
./scripts/build-demo.ps1 -Channel staff -Target web
./scripts/build-demo.ps1 -Channel patient -Target apk
```

`config/demo.json`은 Git 제외 대상입니다. 클라이언트에 포함되는 publishable key는 공개 설정이며 비밀키가 아닙니다.
service_role·secret key·DB 비밀번호·사용자 비밀번호는 앱 설정에 넣지 않습니다.
기본 실행은 로그인 없는 로컬 가상 시연입니다. Cloud 모드(DEMO_MODE=false)는 실제 URL·키가 없으면 설정 안내를 표시합니다.

## 검증

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

DB 검증은 전용 가상 프로젝트 SQL Editor에서 `supabase/tests/security.sql`을 실행합니다.
테스트는 자체 fixture를 만든 뒤 전부 rollback합니다. [검증 결과](docs/verification.md)는 실행 여부와 한계를 구분합니다.

Flutter 3.41.6 / Dart 3.11.4, 의존성은 `pubspec.lock` 기준입니다.
공통 규칙 [AGENTS.md](AGENTS.md), 기존 [서비스 기획](수술-입원-동행앱-기획서.md)·[앱 UI](UI-기획서.md)·[웹 UI](웹-UI-기획서.md)는 유지합니다.

## 로그인 없는 로컬 시연

`flutter run -d chrome`만으로 가상 환자 화면이 바로 열립니다. 상단에서 환자·의료진 화면을 전환할 수 있습니다. 데이터는 한 실행 안에서 유지되며 새로고침하면 초기화됩니다. Supabase Cloud와 두 기기 실시간 연결을 사용하려면 `--dart-define=DEMO_MODE=false`와 기존 공개 연결 설정을 지정하세요. 배포 스크립트는 Cloud 모드를 명시합니다.


## 실제 웹 ↔ 에뮬레이터 연결

2026-10-19 Supabase Free 서울 서버 구축과 실제 양방향 검증을 완료했습니다. [실시간 시연 실행 및 재승인 안내](docs/web-emulator-realtime.md)를 따르세요. 로그인 입력 없는 Cloud 시연은 CLOUD_DEMO=true와 서버의 기기 승인을 사용합니다.

Cloud 시연은 최초 연결 후 Android 앱 재실행·같은 브라우저 프로필/주소의 새로고침·새 탭에서 암호화 저장된 세션을 복원합니다. 로그아웃·앱/사이트 데이터 삭제·다른 브라우저 프로필/주소에서는 새로 연결합니다.

승인된 시연 의료진은 왼쪽 메뉴 **시연 처음부터 시작**으로 가상 A의 진행·일정·안내·알림·확인 기록을 초기화할 수 있습니다. 기기 연결과 권한은 유지되며 환자 앱에 실시간 반영됩니다. 확인창의 ‘취소’는 진행 상태를 보존합니다.

팀원 의료진 웹을 추가할 때는 [팀원 기기 추가 승인](docs/web-emulator-realtime.md#팀원-기기-추가-승인--기존-연결-유지)을 따릅니다. 관리자용 `supabase/add_demo_staff_device.sql`은 기존 환자·의료진 연결을 유지하고 팀원이 전달한 기기 코드 하나만 추가 승인합니다. 초기 구성·교체용 `approve_demo_devices.sql`과 구분하세요.

본인·팀원의 환자 에뮬레이터에서 같은 가상 A를 보려면 [여러 환자 기기 연결](docs/demo-patient-devices.md)을 따릅니다. `supabase/add_demo_patient_device.sql`로 환자 기기만 추가하며 주 환자 연결과 기존 의료진 승인은 유지합니다.
