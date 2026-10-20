# 수술·회진 일정 입력

의료진 환자 상세 → 수술·회진 일정 변경에서 네 일정의 날짜와 시간을 각각 선택한다.

- 날짜: 날짜 버튼의 캘린더에서 선택한다. 기존 날짜를 유지하며 취소하면 변경하지 않는다.
- 직접 시간 입력: 24시간제. 2030 → 20:30은 즉시, 930 → 09:30 및 0:5 → 00:05는 포커스 이동 시 정리한다. 콜론을 직접 입력해도 된다. 빈 값·24:00·12:60은 저장하지 않는다.
- 시간 옆 화살표: 직접 입력창을 비활성화하고 시00~23·분00~59 드롭다운을 표시한다. 다시 화살표를 누르면 선택한 값을 유지하며 직접 입력으로 돌아간다. 저장 중에는 날짜와 시간 변경을 막는다.
- 한국 시간(Asia/Seoul, UTC+09:00)으로 선택하고 UTC로 변환해 기존 publish API에 전달한다. 시작≤끝 정책과 의료진 권한·version 검사는 유지한다. 새 DB 컬럼·패키지 없음. 시간 범위나 실제 의료 일정을 임의로 만들지 않는다.

구현: lib/ui/common/seoul_date_time_field.dart, lib/ui/pages/figma_workspace.dart. UI 상태 date/clock/dropdown/hour/minute는 변경창 안의 임시 선택 값이며 DB 변수가 아니다.

검증: test/schedule_input_test.dart의 날짜 선택·직접 입력·각 드롭다운·모드 전환·유효성·자정/연말 시간대·일정 저장/환자 알림 검사3개 통과. 실제 로컬8342 웹에서 캘린더/드롭다운과442px 패널 표시 확인. docs/schedule-date-calendar.png, schedule-time-dropdown.png, schedule-input-current-panel.png 증빙. 웹 release 빌드90.7초 성공. 실제 Cloud 일정은 저장하지 않아 기존 데이터를 보존했다. Android 재빌드·실기기·외부 배포·커밋/푸시는 이번 의료진 웹 입력 수정에서 수행하지 않았다.
