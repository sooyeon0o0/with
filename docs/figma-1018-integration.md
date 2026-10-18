# 10/18 UI — 실행 앱·웹 기능 연결

2026-10-18 사용자 확인: Figma 클릭 프로토타입이 아니라 **10/18 UI를 실행 Flutter 앱·웹에 적용**합니다.
Figma 원본은 [10/18 UI](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT)이며 원본 캔버스는 변경하지 않았습니다.
기존 디자인 브랜치의 미커밋 작업도 보존했습니다. 구현 브랜치는 `feat/codex/supabase-demo`입니다.

## 화면과 데이터 대응

| 변경 | 환자 화면 / Figma node | 실행 데이터 |
|---|---|---|
| 오늘 일정·현재 상태 | patient / 84:577 | care_cases.stage, 예상시간, 최신 안내 |
| 수술 과정 | surgery / 84:373 → recovery / 85:913 → ward / 85:1079 | stage의 허용 전이, 회복·복귀 시 여정 화면 자동 전환 |
| 금식·복약·회진·면담 안내 | guidance / 85:682 | guidance의 공개 안내, 확정된 회진·면담 일정 |
| 입실 예상시간·지연 | patientDelay / 101:330 | expected_min/max, patient_message |
| 수술·회진·면담 일정 | patientAfterSchedule / 85:1224 | surgery_min/max, rounds_min/max, meeting_message |
| 위 변경의 알림 | patientAlerts / 101:405 | patient_alerts, 알림 선택 시 해당 화면으로 이동 |

의료진 웹은 W02 수술실 현황(1:76), W03 환자 목록(1:196), W04 환자 상세(1:247)에 대응합니다.
현재 조회가 허용된 환자만 표시하며 디자인 예시의 8명을 실제 담당 목록처럼 만들어 내려주지 않습니다.
미개설 방 격자와 가상 수술방 번호는 시연용 시설 배치입니다. 실제 시설 운영 DB와 연동한 결과가 아닙니다.
임의의 처방·투여 상태·예측시간을 자동 생성하지 않고 확인되지 않은 데이터는 확인 중으로 표시합니다.

## 바로 시연하기

```powershell
flutter run -d chrome
```

로그인 없이 환자 화면으로 시작합니다. 상단 시연 도구에서 간호사/의사/환자를 전환합니다.
간호사 웹에서 **4번 수술방의 가상환자 A** 또는 환자 목록 행을 선택하면 상세가 열립니다.
넓은 화면에서는 환자 앱 미리보기가 함께 표시되고, 일반 화면에서는 ‘환자 앱 미리보기’로 열 수 있습니다.
가상 데이터는 **현재 실행의 메모리에만** 유지합니다. 다른 탭·기기와 연결하는 시연은 Cloud 모드가 필요합니다.

1. 간호사로 금식·복약·회진·면담 안내를 수정하고 저장합니다.
2. 환자로 전환해 종 모양 알림 → 새 안내 알림 → guidance에서 같은 내용을 확인합니다.
3. 간호사는 준비→이동→대기→입실을 변경합니다.
4. 의사로 전환해 마취→수술→회복을 확인·변경합니다. 환자의 ‘나의 여정’은 recovery로 바뀝니다.
5. 간호사가 병실 복귀를 변경하면 같은 여정이 ward로 바뀝니다.
6. 의사가 예상시간·지연 안내, 수술·회진 일정을 갱신하면 각 안내 화면과 알림에 반영됩니다.
7. 환자는 알림 화면에서 현재 버전의 안내를 확인할 수 있으며 의료진 웹에 확인 상태가 표시됩니다.

간호사와 의사의 권한을 기존 정책대로 분리했습니다. 간호사의 임의 수술 시작·종료, 예상시간·회진 일정 승인과 신규 지연 문구 승인은 허용하지 않습니다.
간호사 안내 편집은 확인된 가상 안내 전달이며 실제 처방 발행·투여 지시 기능이 아닙니다.

## Supabase 적용

기존 프로젝트에는 SQL Editor에서 `supabase/migrations/202610180001_patient_screens.sql`을 한 번 적용합니다.
새 프로젝트는 `202610150001_demo.sql` → `202610180001_patient_screens.sql` 순서로 적용한 뒤 기존 seed 절차를 따릅니다.
`patient_alerts`가 supabase_realtime publication에 추가되는지 확인합니다.
각각 `supabase/tests/security.sql`, `supabase/tests/patient_screens.sql`을 실행해 오류 없이 rollback까지 도달해야 합니다.

```powershell
flutter run -d chrome --dart-define=DEMO_MODE=false --dart-define=APP_CHANNEL=staff --dart-define-from-file=config/demo.json
```

환자 앱은 같은 프로젝트 설정에 `APP_CHANNEL=patient`를 사용합니다.
키·Auth 계정·실제 Cloud 프로젝트가 제공되지 않아 원격 Auth·Realtime 전달은 이번에 실행하지 않았습니다.
클라이언트 직접 쓰기 권한은 없고, RLS 조회와 담당 관계·역할·버전 검사를 하는 RPC만 사용합니다.
알림은 인증된 앱 내부 목록이며 OS 푸시가 아닙니다. 알림에 내부 메모나 새 환자 개인정보를 복사하지 않습니다.

## 디자인 자산과 검증

- Figma의 11개 프레임에서 `get_design_context`와 스크린샷을 확인해 Flutter로 옮겼습니다.
- 원본 SVG 18개는 `assets/figma/`에 포함했고 임시 Figma 자산 URL을 런타임에서 호출하지 않습니다.
- 설치된 Noto Sans KR 글꼴을 `assets/fonts/`에 포함했습니다. SIL OFL과 Lucide 라이선스도 포함했습니다.
- 정적인 캡처 PNG를 앱 화면으로 사용하지 않습니다. 실제 텍스트·목록·폼·상태로 렌더링합니다.
- 화면 폭이 줄면 스크롤로 접근할 수 있습니다. 의료진 웹은 데스크톱 표·상세 패널 기준입니다.
- 기존 전체 Figma의 보호자 동의·공유 기능, 외부 푸시, 처방 발행은 이번 범위에 포함하지 않았습니다.

구현 진입점: `lib/ui/pages/figma_workspace.dart`, `lib/ui/pages/figma_patient.dart`.
구체적인 실행 결과는 [검증 기록](verification.md)에 추가합니다.

## 2026-10-18 후속 — 의료진 화면 통합
- 사용자 요청으로 별도 의사·간호사 화면 선택을 없애고 ‘의료진 화면’으로 통합했습니다.
- 로그인 없는 로컬 가상 시연의 의료진은 전체 단계·안내·예상시간·일정 변경을 같은 화면에서 사용합니다.
- 위 ‘바로 시연하기’의 간호사/의사 전환 단계는 이제 모두 의료진 화면 안에서 진행합니다.
- 실제 Cloud에서는 동일한 의료진 UI를 사용하되 인증된 계정의 기존 역할별 DB 권한을 유지합니다.
