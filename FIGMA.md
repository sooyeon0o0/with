# 곁 — 현재 앱·웹 UI 기준

2026-12-02: [12월3일 페이지](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/UI-UX---WITH?node-id=1072-1754)의 환자 화면을 현재 Flutter 흐름에 연결했다. 새 통합 안내와 의료진 안내 입력 항목, 검증·Cloud 적용 전제는 [12월 3일 연동 기록](docs/figma-app-20261203.md)을 따른다.

2026-11-19 앱 화면 갱신: 같은 파일의 [앱 수정 2 · 991:906](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=991-906)에 있는 앱 화면만 반영했다. 페이지에 없는 기존 회복실·병실 개별 화면은 유지한다. 최신 화면 대응·검증·시연 범위는 [앱 수정 2 반영 기록](docs/figma-app-20261119.md)을 따른다. 아래 이전 확인 목록은 이력이다.

2026-10-19 사용자 확정: 앞으로 사용할 웹과 앱 UI는 **[10-18 UI](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=0-1)** 파일을 기준으로 한다. 이전 곁 파일과 그 화면 ID·검증 기록은 과거 자료이며 현재 UI 기준이 아니다.

## 현재 디자인 바로 열기

파일 키: `CSwJqPcnFAbu5OwmV5ttQT`. 파일 접근 권한이 있는 Figma 계정으로 연다. 아래 11개 프레임은 2026-10-19 Figma 메타데이터에서 ID·이름·크기를 확인했다. 전체 화면 목록이나 동작·렌더링 검증 완료를 뜻하지 않는다.

| 채널 | 화면 | Figma 링크 |
|---|---|---|
| 의료진 웹 | W02 · 수술실 현황 | [1:76](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=1-76) |
| 의료진 웹 | W03 · 수술 환자 목록 | [1:196](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=1-196) |
| 의료진 웹 | W04 · 환자 상세 패널 | [1:247](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=1-247) |
| 환자 앱 | patient · 하늘 님, 안녕하세요 | [84:577](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=84-577) |
| 환자 앱 | surgery · 수술 과정 | [84:373](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=84-373) |
| 환자 앱 | guidance · 오늘의 안내 | [85:682](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=85-682) |
| 환자 앱 | recovery · 회복실에서 관찰 중이에요 | [85:913](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=85-913) |
| 환자 앱 | ward · 병실로 돌아왔어요 | [85:1079](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=85-1079) |
| 환자 앱 | patientDelay · 입실 예상시간이 바뀌었어요 | [101:330](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=101-330) |
| 환자 앱 | patientAfterSchedule · 수술·회진 안내가 바뀌었어요 | [85:1224](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=85-1224) |
| 환자 앱 | patientAlerts · 알림 | [101:405](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=101-405) |

현재 기준과 확인한 프레임은 [현재 디자인 참조 JSON](docs/design/current-design.json)에 기록한다. 웹 프레임은 1440×1024, 위 앱 프레임은 412×892다. 이전 파일의 화면 개수·노드 ID·검증 결과를 새 파일에 그대로 적용하지 않는다. 보호자를 포함한 전체 기능 범위와 권한·데이터 보호는 [기준 기획서](수술-입원-동행앱-기획서.md)를 따른다.

## 실행 구현 위치

2026-10-21 앱 최신화: 위 앱 8개 프레임과 새 [읽지 않은 알림 홈 730:423](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=730-423)의 실제 디자인·렌더링을 다시 읽어 `feat/codex/figma-app-refresh`에서 반영했다. 날짜·수술방·상태·일정은 현재 승인된 환자 데이터로 표시하며, 새 알림 강조와 읽음 표시는 기존 안내 확인 버전을 재사용한다. 변경·검증·한계는 [앱 최신화 기록](docs/figma-app-20261021.md)을 따른다. 위 2026-10-19 메타데이터 기록은 당시 확인 범위로 보존한다.

Supabase 연동 앱·웹 구현은 같은 저장소의 `feat/codex/supabase-demo` 브랜치와 별도 작업 폴더 `C:/Users/dev_en/Documents/Codex/2026-10-15/referenced-chatgpt-conversation-this-is-an/outputs/gyeot-supabase`에 있다. 해당 브랜치의 `docs/figma-1018-integration.md`에 10/18 UI와 실행 화면의 대응이 기록돼 있다.

현재 `design/codex/journey-timeline` 브랜치의 문서 변경은 실행 코드를 가져오거나 배포하는 작업이 아니다. 이번 확인은 디자인 메타데이터·문서·참조 검사이며 실제 앱·웹 동작을 재검증하지 않았다.

## 이전 디자인 자료 — 이력 보존

이전 파일 키는 `CbopzDjY4qCvBEwZA41dou`다. [이전 Figma 파일](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou)은 2026-09~10-01 제작·수정 이력으로 보존한다. 이전 파일의 29/38개 화면, 의료진 모바일 제거, 웹 3개 시안 제작 기록은 이 파일에만 해당한다.

| 자료 | 이력 용도 |
|---|---|
| [이전 프로토타입 제작 명세](docs/design/figma-prototype.md) | 이전 파일의 제작·검증 기록 |
| [이전 화면 제작 계획](docs/design/screens-plan.json) | 초기 화면 명세 |
| [이전 화면 문구](docs/design/screens-content.json) | 초기 콘텐츠 |
| [이전 화면 상태](docs/design/figma-state.json) | 이전 파일의 노드·상태 |
| [이전 화면·동작 ID](docs/design/figma-runtime-progress.json) | 이전 파일의 연결 기록 |
| [이전 공통 컴포넌트 지도](docs/design/figma-component-map.json) | 이전 파일 전용 컴포넌트 ID |
| [이전 편집 가이드](docs/design/figma-guide-content.md) | 이전 파일 수정 안내 |
| [의료진 모바일 제거 기록](docs/design/staff-mobile-removal.json) | 2026-10-01 이전 파일 수정 기록 |
| [병실 여정 수정 기록](docs/design/ward-journey-update.json) | 이전 파일의 추가 화면·검증 |
| [Lucide 라이선스](docs/design/lucide-LICENSE.txt) | 아이콘 출처·라이선스 |

위 JSON·JS는 .fig 디자인 원본이 아니다. 과거 기록의 fileKey와 노드 ID를 새 파일 키로 일괄 치환하지 않는다. 2026-10-19 기준 변경은 수정 커밋으로 남기며, 이미 푸시한 협업 규칙·과거 디자인 기록은 보존한다.
