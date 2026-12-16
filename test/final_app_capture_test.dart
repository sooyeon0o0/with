import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Renders every Figma `최종본` patient frame. Run with
/// `--dart-define=CAPTURE_FIGMA=true` to write PNGs for visual comparison.
void main() {
  late SupabaseClient client;

  setUpAll(() async {
    await (FontLoader(
      'NotoSansKR',
    )..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'))).load();
  });
  setUp(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() => client.dispose());

  const screens = {
    '01-home': 'patient',
    '02-schedule': 'patientSchedule',
    '03-guidance': 'guidanceOverview',
    '04-sharing': 'sharing',
    '05-journey': 'surgery',
    '06-alerts': 'patientAlerts',
    '07-preop': 'guidancePreop',
    '08-delay': 'patientDelay',
    '09-recovery': 'guidanceRecovery',
    '10-inpatient': 'guidanceInpatient',
    '12-surgery-ward': 'guidanceSurgeryWard',
  };

  for (final size in [const Size(412, 892), const Size(320, 640)]) {
    testWidgets('final patient frames render at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pump();
      await store.refresh();
      final narrow = size.width < 400;

      Future<void> capture(String name) async {
        if (narrow || !const bool.fromEnvironment('CAPTURE_FIGMA')) return;
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('app-final-capture')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('docs/figma-final-20261216')
            ..createSync(recursive: true);
          await File(
            '${dir.path}/app-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      Future<void> show(String screen) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('app-final-capture'),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(fontFamily: 'NotoSansKR'),
              home: Scaffold(
                body: PatientFrame(
                  store: store,
                  screen: screen,
                  navigate: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      for (final entry in screens.entries) {
        await show(entry.value);
        expect(tester.takeException(), isNull, reason: entry.key);
        await capture(entry.key);
      }

      await show('patient');
      await tester.tap(find.text('AI 안내'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture('11-ai');
      await tester.tap(find.byTooltip('AI 안내 닫기'));
      await tester.pumpAndSettle();

      await show('sharing');
      await tester.ensureVisible(find.text('공유 멈추기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('공유 멈추기'));
      await tester.pumpAndSettle();
      expect(find.text('공유를 멈추시겠습니까?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await capture('04-1-stop-sharing');

      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }
}
