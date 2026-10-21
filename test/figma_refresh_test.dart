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
    'created_at': '2026-10-01T08:42:00Z',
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
      final dir = Directory('docs/figma-app-20261021')
        ..createSync(recursive: true);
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
          'stage': screen == 'ward'
              ? 'ward'
              : screen == 'recovery'
              ? 'recovery'
              : 'surgery',
          'expected_min': '2026-10-01T01:20:00Z',
          'expected_max': '2026-10-01T01:40:00Z',
          'surgery_min': '2026-10-01T09:10:00Z',
          'surgery_max': '2026-10-01T09:30:00Z',
          'rounds_min': '2026-10-01T08:00:00Z',
          'rounds_max': '2026-10-01T08:30:00Z',
          'updated_at': '2026-10-01T08:42:00Z',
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
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: Scaffold(
            body: RepaintBoundary(
              key: const ValueKey('capture'),
              child: PatientFrame(
                store: store,
                screen: screen == 'unread' ? 'patient' : screen,
                navigate: (_) {},
                now: DateTime.utc(2026, 10, 1, 8),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (screen == 'patient' || screen == 'unread') {
        expect(find.text('10월 1일 목요일'), findsOneWidget);
        expect(find.text('배정 수술방 · 9번 수술방'), findsOneWidget);
        expect(find.text('투약·수액·회진 안내'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('unread-alert-dot')),
          screen == 'unread' ? findsOneWidget : findsNothing,
        );
      }
      if (screen == 'patientAlerts') {
        expect(find.text('새 알림 · 안내 변경'), findsOneWidget);
        expect(find.text('읽음 · 일정 변경'), findsOneWidget);
      }
      await capture(tester, screen);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }

  testWidgets(
    'acknowledgement clears unread and a newer patient alert lights it again',
    (tester) async {
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pump();
      await store.refresh();
      store.alerts = [
        alert('guidance', 1),
        {...alert('guidance', 99), 'case_id': 'another-patient'},
      ];
      expect(store.hasUnreadAlerts('preview-a'), isTrue);
      await store.repository.acknowledge(store.cases.single);
      // Real repository boundaries, no UI-only read flag or new DB field.
      await store.refresh();
      store.alerts = [alert('guidance', 1)];
      expect(store.hasUnreadAlerts('preview-a'), isFalse);
      store.alerts.add(alert('guidance', 2));
      expect(store.hasUnreadAlerts('preview-a'), isTrue);
      store.dispose();
    },
  );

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
    expect(find.text('오늘').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
