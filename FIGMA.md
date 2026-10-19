# 곁 — Figma 화면 및 연결 자료

2026-10-01 최신 상태: 의료진 모바일 화면 9개와 진입 버튼 2개를 제거하고, 별도 `03 · 의료진 웹` 페이지에 1440px 데스크톱 시안 3개를 제작했다. 환자·보호자·시설 안내 등 모바일 29개 화면과 연결 대상 누락 0건 상태는 유지한다. [최신 제거·검증 기록](docs/design/staff-mobile-removal.json). 아래 38개 화면·26개 검사는 삭제 전 모바일 이력이다.

작성일: 2026-09-17. VS Code에서 디자인을 찾아보기 위한 진입 문서다. 디자인 원본은 아래 Figma 클라우드 파일이며, 이 문서와 첨부 JSON은 `.fig` 원본 내보내기 파일이 아니다.

## 디자인 바로 열기

| 자료 | 링크 |
|---|---|
| 전체 디자인 원본 | [곁 Figma 파일](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou) |
| 클릭하며 시연하기 | [로그인부터 프로토타입 시작](https://www.figma.com/proto/CbopzDjY4qCvBEwZA41dou?node-id=7-53&starting-point-node-id=7%3A53&page-id=0%3A1&scaling=scale-down) |
| 편집 가이드 | [가이드 프레임](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=6-17) |
| 의료진 웹 — 수술실 현황 | [W02 수술실 현황](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=122-963) |
| 의료진 웹 — 수술 환자 목록 | [W03 수술 환자 목록](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=122-964) |
| 의료진 웹 — 환자 상세 패널 | [W04 환자 상세 패널](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=122-965) |
| 환자 병실 여정 | [회진·투약·수액 화면](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=10-154) |
| 보호자 병실 여정 | [공유 허용 항목 화면](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=10-562) |
| 보호자 초기 여정 | [초기 여정 화면](https://www.figma.com/design/CbopzDjY4qCvBEwZA41dou?node-id=54-1286) |

파일 키: `CbopzDjY4qCvBEwZA41dou` · 팀: `with`. 파일을 볼 권한이 있는 Figma 계정으로 로그인한다.

## VS Code에서 화면 보기

1. 이 프로젝트 폴더를 VS Code에서 연다.
2. 확장 메뉴에서 공식 [Figma for VS Code](https://marketplace.visualstudio.com/items?itemName=figma.figma-vscode-extension)를 설치한다. 확장 ID는 `figma.figma-vscode-extension`이며 프로젝트 추천 목록에도 등록했다.
3. 활동 표시줄의 Figma를 열고 원본 파일에 접근 가능한 계정으로 로그인한다.
4. Figma 패널의 **Files**에서 해당 디자인을 선택한다. 원하는 프레임을 선택해 화면과 속성을 확인한다.
5. 파일을 찾기 어렵다면 위 원본 링크를 Figma에서 열고 Dev Mode에서 최상위 프레임을 선택한다. Inspect 패널의 레이어 이름 옆 Options → **Open in VS Code**를 사용한다. 공식 안내는 이 경로에서 코드 언어를 CSS로 지정하도록 안내한다. 앱 구현 언어는 계속 Flutter/Dart다.

설치 추천은 자동 설치·로그인·연결 완료를 뜻하지 않는다. Dev Mode 이용 가능한 계정·좌석이 필요하다. 현재 계정의 이용 권한과 VS Code 연결 성공 여부는 이번 작업에서 확인하지 않았다. 세부 조건은 [공식 연결 안내](https://help.figma.com/hc/en-us/articles/15023121296151-Figma-for-VS-Code)와 위 확장 페이지에서 확인한다.

## 첨부 자료

아래 자료는 프로젝트의 `docs/design/`에 있으며 링크로 함께 제공한다. JSON·JS는 제작 기록과 검증 자료이고 Figma로 가져오는 디자인 원본 형식이 아니다.

| 자료 | 용도 |
|---|---|
| [프로토타입 제작·인계 명세](docs/design/figma-prototype.md) | 역할별 화면 구성, 기획 대응, 제작 및 검증 기록 |
| [화면 제작 계획](docs/design/screens-plan.json) | 초기 화면 명세 |
| [화면 문구](docs/design/screens-content.json) | 화면별 콘텐츠 자료 |
| [화면·동작 ID 기록](docs/design/figma-runtime-progress.json) | 기존 화면 및 연결 참조 |
| [공통 컴포넌트 지도](docs/design/figma-component-map.json) | 재사용 컴포넌트 참조 |
| [편집 가이드 내용](docs/design/figma-guide-content.md) | 디자인 수정 안내 |
| [여정 타임라인 수정 기록](docs/design/journey-timeline-update.json) | 시간 열과 단계 표시 변경 |
| [최신 병실 여정 수정 기록](docs/design/ward-journey-update.json) | 추가 화면 ID, 공유 설정, 검증 결과 |
| [병실 여정 검증 코드](docs/design/ward-journey-qa.js) | 당시 검증에 사용한 코드 |
| [Lucide 라이선스](docs/design/lucide-LICENSE.txt) | 아이콘 출처의 라이선스 |

2026-09-16 기록 기준 모바일은 총 38개 화면, 저장 동작 검사 26개 통과 이력이며 이후 의료진 모바일 9개가 제거됐다. 2026-10-01에는 의료진 웹 3개 화면의 레이어 구조·글꼴·placeholder·이미지 fill과 1440×1024 렌더링을 확인했다. 모든 의료 데이터는 가상 시연 자료이며 Flutter 또는 웹 화면 구현 완료를 의미하지 않는다.

VS Code에서 이 문서를 열고 `Ctrl+Shift+V`로 미리 보면 위 화면·자료 링크를 선택할 수 있다.
