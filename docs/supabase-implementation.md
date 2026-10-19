# 기존 구조 분석과 구현

## 확인한 기존 상태

2026-10-15, 원본 `C:/Users/dev_en/Documents/CapstoneProject_26(2)`과 origin/main `68cc1ed` 확인.
‘졸업프로젝트26_2’ 이름의 Documents 폴더는 비어 있었고 기존 Codex 프로젝트 대화는 CapstoneProject 경로를 사용하고 있었습니다.
원본 디자인 브랜치에는 미커밋 문서·Figma 변경이 있어 그대로 보존했습니다.
구현은 같은 저장소의 별도 Git 작업 폴더, `feat/codex/supabase-demo`에서 진행합니다.

기존 실행 코드는 `lib/main.dart`의 Hello World뿐이며, 의료진 웹·백엔드·기능 테스트는 없었습니다.
Flutter 3.41.6 / Dart 3.11.4, Android 플랫폼과 flutter_lints가 있었고,
`api/`, `features/`, `repositories/` 등의 디렉터리는 예정 구조였습니다.
서비스 v0.6·앱 UI v0.2·웹 UI v0.3, Figma 자료는 실행 기능과 구분했습니다.
웹 기술 스택은 미정이었으므로 같은 Flutter 프로젝트를 두 채널로 빌드해 유지 비용을 줄였습니다.

## 이번 구현

| 경로 | 역할 |
|---|---|
| `lib/main.dart` | 공개 연결 설정 검증, Supabase 초기화 |
| `lib/app/demo_app.dart` | 공통 테마, 이메일·비밀번호 로그인, 앱 복귀 시 재연결 |
| `lib/core/models/care_case.dart` | 8단계 타입·역할별 동작 표시, KST 표시 |
| `lib/repositories/care_repository.dart` | DB 조회와 승인된 RPC 호출 |
| `lib/services/demo_store.dart` | Auth 이벤트·Realtime·권한 재조회·상태 정리 |
| `lib/ui/pages/dashboard.dart` | 환자 타임라인·의료진 담당 환자·변경 확인창 |
| `supabase/migrations/202610150001_demo.sql` | 스키마·RLS·인가 RPC·감사·publication |
| `supabase/seed_demo.sql` | 관리자가 생성한 가상 계정에만 시연 데이터 연결 |

의료진의 단계·예상 입실 범위·공개 안내 변경 → 환자 앱 반영.
환자의 ‘안내를 확인했어요’ → 의료진 웹의 해당 버전 확인 상태 반영.
새 의료진 변경 후에는 이전 버전 확인을 미확인으로 표시합니다.
동시 수정은 version과 행 잠금으로 검사하며 충돌 시 덮어쓰지 않습니다.
의사는 신규 공개 안내를 저장하면서 승인하며 간호사의 임의 공개 문구 변경은 거부합니다.
10분 이동 버튼은 가상 시연 값이며 실제 입실·회복 예측 산식이 아닙니다.

## 접근과 보안

| 역할 | 읽기 | 쓰기 |
|---|---|---|
| 미인증 | 없음 | 없음 |
| 환자 | 본인 care_cases와 확인 기록 | 본인 현재 버전 안내 확인 RPC |
| 간호사 | 활성 담당 환자·확인·내부 메모 | 준비→이동→대기→입실, 회복→병실 복귀 |
| 의사 | 활성 담당 환자·확인·내부 메모 | 입실→마취→수술→회복, 예상시간·공개 안내 |
| 담당 외 의료진 | 담당 환자 데이터 없음 | 없음 |
| 보호자 | 이번 구현에서는 없음 | 없음 |

모든 테이블 RLS 활성화, 클라이언트 직접 INSERT/UPDATE/DELETE 권한 제거.
역할·담당 관계는 관리자만 관리합니다. 회원가입 metadata·화면 채널 선택은 권한 근거가 아닙니다.
쓰기 RPC는 고정 search_path를 가진 SECURITY DEFINER이며 매 요청 활성 프로필·담당 관계·상태 전이·버전을 검사합니다.
의료진 내부 메모는 별도 테이블이므로 환자 응답과 Realtime payload에 포함되지 않습니다.
audit_events는 행위자·가상 건 ID·동작·시각만 기록하고 클라이언트에 조회 권한이 없습니다.
세션은 메모리에만 유지하며 새로고침·앱 재시작 후 다시 로그인합니다.
로그아웃·계정 변경·재조회 시작 시 화면 데이터를 비우고 요청 세대로 늦은 응답을 버립니다.
Realtime 장애 시 데이터를 숨기며, 30초마다 서버에서 담당 관계와 읽기 권한을 재검증합니다.
담당 해제는 `active=false`로 하고 행 자체는 유지해 본인의 해제 이벤트가 전달되게 합니다.
오프라인으로 보관하는 환자 데이터·푸시 payload는 없습니다.

## 경계와 남은 기능

기존 기능 코드는 없었으므로 새 시연 흐름을 추가했고, 기획·Figma 문서는 보존했습니다.
이번 화면은 실시간 연동 검증용이며 Figma 전체 화면의 정밀 구현은 아닙니다.
기획의 보호자 연결·항목별 동의·철회, 수술실 격자·소독 상태·미개설 방,
앞 일정 잔여시간, 회진·금식·면회·투약 조회·외부 푸시·비밀번호 복구 UI는 아직 구현하지 않았습니다.
보호자 역할을 선택해 데이터를 노출하는 임시 우회도 두지 않았습니다.
원본 코드의 기존 기능 보존과 기획 전체 완성은 별개입니다.
실제 Supabase 프로젝트가 설정되기 전에는 Auth 네트워크·Realtime 전달·Cloud RLS를 검증 완료로 볼 수 없습니다.

## 공식 근거

2026-10-15 확인: [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security),
[Flutter 초기화](https://supabase.com/docs/reference/dart/initializing),
[Realtime](https://supabase.com/docs/guides/realtime/postgres-changes).
기본 Realtime 테이블 활성화와 SELECT RLS가 모두 필요합니다.

## 후속 사용자 결정: 로그인 없는 시연

기본 실행은 DEMO_MODE=true인 로컬 가상 데이터 모드입니다. 로그인 화면을 건너뛰고 역할을 전환해 볼 수 있습니다. preview_care_repository.dart는 메모리 데이터에만 접근하며 Supabase 호출이나 권한 변경을 수행하지 않습니다. 한 실행 안에서 화면 사이에만 데이터가 유지됩니다. 기존 Cloud 실행과 배포 스크립트는 DEMO_MODE=false를 명시하고 Auth/RLS를 그대로 사용합니다.
