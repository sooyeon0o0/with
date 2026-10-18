# 웹 ↔ Android 에뮬레이터 실시간 시연

2026-10-19 확인: 서버 연동 코드·SQL은 있지만 실제 Cloud URL/공개키 설정은 제공되지 않았습니다.
8341의 기존 화면은 로컬 메모리 시연이며, 서로 다른 실행·기기와 데이터를 공유하지 않습니다.

## 연결에 필요한 설정

1. 기존 Supabase 프로젝트의 Project URL과 publishable key를 `config/demo.json`에 설정합니다. 예제는 `config/demo.example.json`입니다.
2. [배포 안내](demo-deployment.md)의 두 마이그레이션·가상 Auth 계정·seed 적용을 마칩니다.
3. Realtime publication에 `care_cases`, `patient_receipts`, `care_assignments`, `profiles`, `patient_alerts`가 포함됐는지 확인합니다.
4. 비밀번호·secret/service_role 키는 앱 빌드나 설정 파일에 넣지 않습니다. 필요한 Auth 계정 인증은 각 화면에서 직접 진행합니다.

## 두 실행을 같은 서버에 연결

Android Studio에서 에뮬레이터를 실행한 뒤 터미널 두 개에서 각각 실행합니다.

```powershell
# 의료진 웹: http://127.0.0.1:8342
.\scripts\run-realtime-demo.ps1 -Target web
```

```powershell
# 환자 앱: 실제 기기 ID가 다르면 DeviceId를 변경
.\scripts\run-realtime-demo.ps1 -Target app -DeviceId emulator-5554
```

두 실행은 `DEMO_MODE=false`를 강제하므로 설정 누락을 로컬 시연 성공으로 처리하지 않습니다.
환자는 `patient-a@example.test`, 의료진은 배정된 가상 계정으로 서버 인증합니다.
의료진 웹은 하나지만 기존 서버의 간호사·의사 역할별 변경 권한은 유지합니다.
현재 로그인 생략은 로컬 메모리 시연에만 적용됩니다. 실제 서버에서 비밀번호 입력도 생략하려면 별도 시연 인증 방식을 서버에 구성해야 합니다.

## 검증 순서

1. 의료진 웹에서 가상환자 A의 금식 안내 변경 → 에뮬레이터의 알림과 guidance 반영.
2. 허용된 계정으로 단계 변경 → 에뮬레이터의 여정 화면 반영.
3. 의사 계정의 수술·회진 일정 변경 → patientAfterSchedule 및 알림 반영.
4. 환자 앱에서 안내 확인 → 웹의 확인 상태 반영.
5. 한쪽 네트워크를 끊으면 연결 오류를 표시하고, 재연결 후 최신 상태 확인.

두 기기는 PC의 로컬 주소로 DB를 조회하지 않고 같은 Supabase HTTPS/WSS 주소에 직접 접속합니다.
프로젝트 설정 전에는 위 시나리오를 검증한 것으로 기록하지 않습니다.
