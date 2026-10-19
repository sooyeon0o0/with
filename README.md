# with

입원부터 수술·회복까지 환자의 일정과 진행 상황을 안내하고, 환자가 허용한 정보만 보호자에게 공유하는 Flutter 기반 졸업 프로젝트입니다.

## 현재 상태

- 2026-10-19 사용자 확정 UI: [10-18 UI](https://www.figma.com/design/CSwJqPcnFAbu5OwmV5ttQT/10-18-UI?node-id=0-1)의 앱·웹. 현재 화면 링크·별도 구현 브랜치·이전 디자인 이력은 [FIGMA.md](./FIGMA.md)에서 확인한다.
- 아래 기본 프로젝트·구현 전 설명은 현재 디자인 브랜치의 코드 상태이며, Supabase 연동 구현은 같은 저장소의 `feat/codex/supabase-demo` 브랜치에서 진행됐다.

- Android 대상 Flutter 기본 프로젝트 생성
- 공통 엔지니어링 규칙: [AGENTS.md](./AGENTS.md)
- 제품 기획: [수술-입원-동행앱-기획서.md](./수술-입원-동행앱-기획서.md)
- 기능 코드는 아직 구현 전이며 가상 데이터만 사용할 예정

## 개발 환경

- Flutter 3.41.6 (stable)
- Dart 3.11.4
- Android SDK/AVD는 Android Studio에서 관리하고 VS Code의 Flutter/Dart 확장에서 사용

## 기본 명령

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

브랜치 및 개인정보·권한 규칙은 작업 전에 `AGENTS.md`에서 확인합니다.
