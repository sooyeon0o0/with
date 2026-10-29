# RPC 버전 충돌 요청 출처 확인

2026-10-29 · `update_care_case`의 `40001 conflict: refresh required` 전용 진단.

Cloud `gyeot-demo`에 `202610290001_rpc_conflict_diagnostics.sql` 적용 완료.
기존 함수의 공백 제외 MD5가 원본 `cc1d7c26ec0d6bd52468545d54b25e69`와 같음을 확인한 뒤 적용했다.
최종 Cloud/저장소 함수 본문 해시는 `f966637c1e7312121c47398c9f1700a0`으로 일치한다.
권한 검사·정상 상태 전이·버전 충돌 거부와 기존 함수 권한은 유지한다.

## 확인 방법

Supabase → Logs → Postgres의 검색창에 `gyeot_rpc_conflict`를 입력한다.
이 검색은 함수 적용 SQL 문장도 포함할 수 있으므로 `gyeot_rpc_conflict {`로 시작하는 LOG 행을 연다.
Explorer에서는 다음 읽기 전용 쿼리로 진단 이벤트만 조회한다.

```sql
select timestamp, event_message
from logs
where source = 'postgres_logs'
  and startsWith(event_message, 'gyeot_rpc_conflict ')
order by timestamp desc
limit 100;
```

| 필드 | 의미 |
|---|---|
| actor_id | 서버가 확인한 `auth.uid()`. 승인 때 등록한 시연 연결 계정 UUID와 대조 |
| case_id | 요청 대상 가상 사례 ID |
| operation / result | `update_care_case` / `version_conflict` |
| requested_version / current_version | 요청 버전과 서버 버전. 요청 누락 시 null |
| client_label | 새 빌드의 `staff-web`, `patient-android` 등. 구형/별도 클라이언트는 `legacy-or-external` |
| agent_kind | 원본 User-Agent를 저장하지 않고 browser/dart/node/curl/python/unknown으로 분류 |

관리자는 actor_id를 `public.profiles.id` 및 `public.care_assignments.staff_id`와 대조한다.
계정 UUID는 물리 기기의 하드웨어 ID나 실제 사람의 신원을 증명하지 않는다.
동일 계정 세션을 여러 환경에서 사용하면 구분에 한계가 있다.
client_label과 agent_kind는 요청자가 바꿀 수 있는 진단 힌트이며 인가 근거로 사용하지 않는다.
이 기능은 모든 HTTP 요청이나 다른 RPC의 모든 오류를 기록하는 전역 추적 기능은 아니다.
추가 수집 없이도 기존 클라이언트의 동일 버전 충돌은 계정 단위로 즉시 기록된다.

## 기록 범위와 클라이언트 배포

- `RAISE LOG`를 사용하므로 실패 요청의 트랜잭션이 롤백돼도 서버 로그가 남는다.
- 권한 검사를 통과한 뒤 버전이 충돌할 때만 기록한다. 담당 외 요청에는 현재 버전 등을 남기지 않는다.
- 토큰, 원본 헤더/IP/접속 URL, 환자명, 안내 문구, 수술 단계/예상시간을 진단 로그에 복제하지 않는다.
- 새 클라이언트는 기존 표준 `x-client-info`에 `gyeot/<채널>-<플랫폼>/1`을 전송한다. 새 커스텀 헤더나 의존성은 추가하지 않는다.
- `lib/main.dart` 표식은 다음 웹/Android 빌드·배포 후부터 전송된다. 이번 작업에서 웹 외부 배포나 Android 재설치는 하지 않았다.
- 로그는 Supabase 프로젝트의 보존 기간을 따르므로 재발 시 보존 기간 내에 확인한다.
- 이전 오류의 요청 출처를 소급해서 복원하지는 못한다. 반복 요청의 최초 원인은 아직 미확인이다.

## 검증

- 임시 PGlite 0.5.10에서 모든 마이그레이션과 기존 SQL 67개 검사 및 복수 환자 기기 45개 검사 통과.
- `scripts/test-rpc-conflict-diagnostics.mjs`: 승인 계정/버전 식별, 거부 후 행 불변·로그 잔존, null 버전, 누락/잘못된 JSON/위조 헤더, 담당 외·환자 거부, 민감 문자열 미포함, 정상 저장 무로그 확인.
- Flutter 분석 문제 0, 전체 43개 테스트와 Dart 포맷 검사 통과.
- 실제 Cloud에서 트랜잭션 안에 가상 진단 계정·사례를 만들고 12번 버전에 11번 요청을 보내 거부 및 LOG를 확인했다. 롤백 후 테스트 계정·사례가 없음을 확인했다.
- Cloud 11:02:51 KST LOG에서 가상 actor `79000000-0000-0000-0000-000000000002`, case 끝 `0020`, `staff-web`, `browser`, 요청11/현재12 확인. 이 시각의 이벤트는 의도한 진단 검사이며 기존 반복 장애의 재발을 뜻하지 않는다.
- 원래 오류는 10:47:31 KST 프로젝트 재시작 후 관찰 범위에서 중단됐으나 최초 호출자는 여전히 미확인. 재시작을 근본 원인 수정으로 기록하지 않는다.

```powershell
$env:PGLITE_MODULE_PATH = "$env:TEMP/gyeot-sql-test/node_modules/@electric-sql/pglite/dist/index.js"
node scripts/test-rpc-conflict-diagnostics.mjs
```
