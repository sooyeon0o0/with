import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';

void main() {
  late SupabaseClient client;
  setUpAll(() async {
    final font = FontLoader('NotoSansKR')
      ..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'));
    await font.load();
  });
  setUp(
    () => client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());

  Map<String, dynamic> alert(String screen, int version) => {
    'id': 'alert-$version',
    'case_id': 'preview-a',
    'case_version': version,
    'screen': screen,
    'created_at': '2026-12-03T08:42:00Z',
    'title': screen == 'guidance' ? '금식·복약 안내 갱신' : '수술·회진 일정 변경',
  };

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_FIGMA')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory(
        const String.fromEnvironment(
          'FIGMA_CAPTURE_DIR',
          defaultValue: 'docs/figma-app-20261119',
        ),
      )..createSync(recursive: true);
      await File(
        '${dir.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final screen in [
    'patient',
    'unread',
    'surgery',
    'recovery',
    'ward',
    'guidance',
    'guidanceOverview',
    'guidanceRecovery',
    'guidanceWard',
    'guidanceDetails',
    'sharing',
    'usabilityFeedback',
    'patientDelay',
    'patientAfterSchedule',
    'patientAlerts',
  ]) {
    testWidgets('latest Figma $screen renders at 412x892 with current data', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pump();
      await store.refresh();
      store.cases = [
        CareCase.fromJson({
          'id': 'preview-a',
          'display_name': '가상환자 A',
          'room_number': 9,
          'room_order': 1,
          'version': 8,
          'stage': screen == 'ward' || screen == 'guidanceWard'
              ? 'ward'
              : screen == 'recovery' || screen == 'guidanceRecovery'
              ? 'recovery'
              : 'surgery',
          'expected_min': '2026-12-03T01:20:00Z',
          'expected_max': '2026-12-03T01:40:00Z',
          'surgery_min': '2026-12-03T09:10:00Z',
          'surgery_max': '2026-12-03T09:30:00Z',
          'rounds_min': '2026-12-03T08:00:00Z',
          'rounds_max': '2026-12-03T08:30:00Z',
          'updated_at': '2026-12-03T08:42:00Z',
          'patient_message': '일정이 다소 늦어지고 있어요',
          'guidance': {
            'fasting': '공개된 안내 확인 중',
            'medication': '진통제 14:00 예정 · 투여 전',
            'rounds': '회진 시간 재확인 중',
            'infusion': '가상 수액 A · 진행 중',
          },
        }),
      ];
      store.alerts = screen == 'unread' || screen == 'patientAlerts'
          ? [alert('guidance', 8), alert('patientAfterSchedule', 6)]
          : [];
      store.acknowledgements = {'preview-a': 6};
      store.readAlertIds = {'alert-6'};
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('capture'),
              child: PatientFrame(
                store: store,
                screen: screen == 'unread'
                    ? 'patient'
                    : {'guidanceRecovery', 'guidanceWard'}.contains(screen)
                    ? 'guidance'
                    : screen,
                navigate: (_) {},
                now: DateTime.utc(2026, 12, 3, 8),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (screen == 'patient' || screen == 'unread') {
        expect(find.text('12월 3일 목요일'), findsOneWidget);
        expect(find.text('나의 여정'), findsWidgets);
        expect(find.text('보호자 공유'), findsOneWidget);
      }
      if (screen == 'patientAlerts') {
        expect(find.textContaining('새 알림 · 안내 변경'), findsOneWidget);
        expect(find.textContaining('읽음 · 일정 변경'), findsOneWidget);
        expect(find.text('안내를 확인했어요'), findsNothing);
      }
      if (screen == 'guidanceOverview') {
        expect(find.text('수술방 · 보호자 대기'), findsOneWidget);
        expect(find.text('수술 전 준비'), findsOneWidget);
        expect(find.text('회복실 · 면회'), findsOneWidget);
        expect(find.text('입원 · 퇴원'), findsOneWidget);
      }
      await capture(tester, screen);
      if (screen == 'unread') {
        expect(find.text('가상환자 A님, 안녕하세요'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('final-scroll-patient')),
          findsOneWidget,
        );
      }
      if (screen == 'guidanceOverview') {
        expect(find.text('단계별 안내 보기'), findsNothing);
        expect(find.text('금식·대기 장소 자세히 보기'), findsNothing);
      }
      if (screen == 'guidanceRecovery') {
        expect(find.text('회복실에서 관찰 중'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }

  testWidgets('care acknowledgement is separate from reading individual alerts', (
    tester,
  ) async {
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pump();
    await store.refresh();
    store.alerts = [
      alert('guidance', 1),
      {...alert('guidance', 99), 'case_id': 'another-patient'},
    ];
    expect(store.hasUnreadAlerts('preview-a'), isTrue);
    await store.repository.acknowledge(store.cases.single);
    // Clinical acknowledgement must not read notifications the patient has not opened.
    await store.refresh();
    store.alerts = [alert('guidance', 1)];
    expect(store.hasUnreadAlerts('preview-a'), isTrue);
    store.readAlertIds = {'alert-1'};
    expect(store.hasUnreadAlerts('preview-a'), isFalse);
    store.alerts.add(alert('guidance', 2));
    expect(store.hasUnreadAlerts('preview-a'), isTrue);
    store.dispose();
  });

  testWidgets('narrow screen with large text keeps navigation accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pump();
    await store.refresh();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: PatientFrame(
              store: store,
              screen: 'patient',
              navigate: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('일정').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  for (final size in [const Size(412, 892), const Size(320, 640)]) {
    testWidgets('final app navigation, sharing and chat at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pump();
      await store.refresh();
      var screen = 'patient';
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: StatefulBuilder(
            builder: (context, setScreen) => Scaffold(
              body: RepaintBoundary(
                key: const ValueKey('capture'),
                child: PatientFrame(
                  store: store,
                  screen: screen,
                  navigate: (value) => setScreen(() => screen = value),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI 안내'));
      await tester.pumpAndSettle();
      expect(find.text('정해진 답변으로 안내해요'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '전송'), findsOneWidget);
      await capture(tester, size.width == 412 ? 'chat' : 'chat-narrow');
      await tester.enterText(find.byType(TextField), '수술 예상시간을 알려주세요');
      await tester.ensureVisible(find.text('전송'));
      await tester.tap(find.text('전송'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await tester.ensureVisible(find.byTooltip('AI 안내 닫기'));
      await tester.tap(find.byTooltip('AI 안내 닫기'));
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(find.text('보호자 공유'));
      await tester.pumpAndSettle();
      expect(find.text('보호자와 나눌 정보'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('final-scroll-sharing')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('공유 멈추기'));
      await tester.pumpAndSettle();
      expect(find.text('공유를 멈추시겠습니까?'), findsOneWidget);
      await tester.tap(find.text('공유 멈추기').last);
      await tester.pumpAndSettle();
      expect(find.text('공유가 중지되었습니다'), findsOneWidget);
      final before = store.cases.single;
      await tester.tap(find.text('가').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.text('나의 여정'), findsWidgets);
      await tester.tap(find.text('일정'));
      await tester.pumpAndSettle();
      expect(find.text('오늘 일정'), findsOneWidget);
      await tester.tap(find.text('안내').last);
      await tester.pumpAndSettle();
      expect(find.text('수술방 · 보호자 대기'), findsOneWidget);
      expect(store.cases.single.version, before.version);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }

  testWidgets('bottom bar stays the same on every patient screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pump();
    await store.refresh();
    var screen = 'patient';
    late void Function(String) go;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setScreen) {
            go = (value) => setScreen(() => screen = value);
            return Scaffold(
              body: PatientFrame(store: store, screen: screen, navigate: go),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    Rect? first;
    for (final target in [
      'patient',
      'surgery',
      'patientSchedule',
      'guidanceOverview',
      'guidancePreop',
      'sharing',
    ]) {
      go(target);
      await tester.pumpAndSettle();
      final home = tester.getRect(find.bySemanticsLabel('홈').last);
      first ??= home;
      expect(home, first, reason: 'bottom bar moved on $target');
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
