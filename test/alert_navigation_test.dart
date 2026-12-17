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
  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_ALERT_READS')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('alert-capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('docs/alert-read-20261126')
        ..createSync(recursive: true);
      await File(
        '${dir.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  late SupabaseClient client;
  setUpAll(() async {
    await (FontLoader(
      'NotoSansKR',
    )..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'))).load();
  });
  setUp(
    () => client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());

  testWidgets(
    'opening each alert renders its destination and reads only that ID',
    (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pump();
      await store.enterPreview('staff');
      await store.repository.update(
        store.cases.single,
        stage: CareStage.waiting,
        shiftMinutes: 15,
        message: '가상 승인 문구 · 예정대로 진행돼요',
      );
      await store.refresh();
      await store.repository.publish(store.cases.single, 'guidance', {
        'fasting': '가상 금식 원문',
        'medication': '가상 복약 확인 중',
        'water': '불허',
        'guardian_waiting_room': '가상 2층 보호자 대기실',
      });
      await store.refresh();
      await store.repository.publish(store.cases.single, 'schedule', {
        'surgery_min': '2026-11-26T05:00:00Z',
        'surgery_max': '2026-11-26T05:30:00Z',
        'rounds_min': '2026-11-26T06:00:00Z',
        'rounds_max': '2026-11-26T06:30:00Z',
        'meeting': '가상 면담 안내',
      });
      await store.enterPreview('patient');
      final alerts = List<Map<String, dynamic>>.of(store.alerts);
      expect(alerts.length, 4);
      var page = 'patientAlerts';
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: StatefulBuilder(
            builder: (context, change) => Scaffold(
              body: ListenableBuilder(
                listenable: store,
                builder: (context, _) => RepaintBoundary(
                  key: const ValueKey('alert-capture'),
                  child: PatientFrame(
                    store: store,
                    screen: page,
                    navigate: (s) => change(() => page = s),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(store.readAlertIds, isEmpty);
      await capture(tester, 'unread-list');
      var readCount = 0;
      for (final a in alerts) {
        final title = find.text(a['title'] as String);
        await tester.ensureVisible(title);
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(
          page,
          {
            'surgery': 'surgery',
            'guidance': 'guidancePreop',
            'patientDelay': 'patientDelay',
            'patientAfterSchedule': 'patientSchedule',
          }[a['screen']],
        );
        expect(find.text('선택한 알림'), findsOneWidget);
        expect(find.text('아래는 현재 확인된 최신 정보입니다.'), findsNothing);
        expect(find.textContaining(RegExp('바뀌었어요|갱신됐어요')), findsWidgets);
        expect(find.text(a['title'] as String), findsOneWidget);
        await capture(tester, 'destination-${a['screen']}');
        if (a['screen'] == 'guidance') {
          expect(find.text('가상 금식 원문'), findsOneWidget);
          expect(find.text('가상 복약 확인 중'), findsOneWidget);
          expect(find.text('불허'), findsOneWidget);
          expect(find.text('수술 전 안내'), findsOneWidget);
        }
        expect(store.isAlertUnread(a), isFalse);
        expect(store.readAlertIds.length, ++readCount);
        expect(store.acknowledgements, isEmpty);
        if (a['screen'] == 'patientDelay') {
          expect(
            find.text('가상 승인 문구 · 예정대로 진행돼요\n변경이 생기면 확인된 내용으로 다시 알려드려요.'),
            findsOneWidget,
          );
          expect(find.text('일정 지연 안내'), findsNothing);
        }
        // A screen opened from an alert has a back arrow to the alert list.
        await tester.tap(find.bySemanticsLabel('알림 목록으로 돌아가기'));
        await tester.pumpAndSettle();
        expect(page, 'patientAlerts');
        expect(find.textContaining('읽음 ·'), findsNWidgets(readCount));
        if (readCount == 1) await capture(tester, 'one-read-list');
      }
      await store.refresh();
      expect(store.readAlertIds.length, 4);
      expect(store.hasUnreadAlerts(store.cases.single.id), isFalse);
      await store.enterPreview('staff');
      await store.repository.update(
        store.cases.single,
        stage: CareStage.entered,
      );
      await store.enterPreview('patient');
      expect(store.readAlertIds.length, 4);
      expect(store.hasUnreadAlerts(store.cases.single.id), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );

  testWidgets(
    'missing destination, another case and staff cannot write read state',
    (tester) async {
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pump();
      await store.enterPreview('staff');
      await store.repository.update(
        store.cases.single,
        stage: CareStage.waiting,
      );
      await store.refresh();
      final alert = store.alerts.single;
      expect(await store.markAlertRead(alert), isFalse);
      await expectLater(
        store.repository.markAlertRead(alert['id'] as String),
        throwsStateError,
      );
      await store.enterPreview('patient');
      expect(
        await store.markAlertRead({...alert, 'case_id': 'other-case'}),
        isFalse,
      );
      expect(await store.markAlertRead({...alert, 'screen': 'staff'}), isFalse);
      await expectLater(
        store.repository.markAlertRead('unknown'),
        throwsStateError,
      );
      expect(store.readAlertIds, isEmpty);
      expect(await store.markAlertRead(alert), isTrue);
      await store.enterPreview('staff');
      await store.repository.restartDemo(store.cases.single);
      await store.enterPreview('patient');
      expect(store.alerts, isEmpty);
      expect(store.readAlertIds, isEmpty);
      store.dispose();
    },
  );
}
