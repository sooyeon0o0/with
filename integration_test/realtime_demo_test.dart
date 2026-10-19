import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gyeot/main.dart' as app;
import 'package:gyeot/app/demo_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Cloud web update reaches Android and receipt returns to web',
    (tester) async {
      await app.main();
      await tester.pump();
      final store = tester.widget<DemoApp>(find.byType(DemoApp)).store;
      // No token or password is printed. This ID lets the project admin approve
      // only this synthetic demonstration device, never arbitrary signups.
      debugPrint('DEMO_PATIENT_DEVICE=${store.client.auth.currentUser!.id}');
      Future<void> until(bool Function() ready) async {
        final deadline = DateTime.now().add(const Duration(minutes: 8));
        while (!ready()) {
          if (DateTime.now().isAfter(deadline)) fail('Realtime demo timed out');
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();
        }
      }

      await until(() => store.connected && store.cases.isNotEmpty);
      debugPrint('DEMO_PATIENT_READY_FOR_WEB_UPDATE');
      await until(
        () =>
            store.cases.isNotEmpty &&
            store.cases.single.guidance['fasting'] == '실시간 연결 검증 완료 · 가상 금식 안내',
      );
      expect(store.connected, isTrue);
      await tester.tap(find.byTooltip('알림'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('금식·복약·회진·면담 안내 갱신').first);
      await tester.pumpAndSettle();
      expect(find.text('실시간 연결 검증 완료 · 가상 금식 안내'), findsOneWidget);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      final bytes = await binding.takeScreenshot('realtime-patient');
      await File(
        '${Directory.systemTemp.path}/realtime-patient.png',
      ).writeAsBytes(bytes);
      await tester.tap(find.byTooltip('알림'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('안내를 확인했어요'));
      await tester.pumpAndSettle();
      await until(
        () =>
            store.cases.isNotEmpty &&
            store.acknowledgements[store.cases.single.id] ==
                store.cases.single.version,
      );
      expect(store.error, isNull);
      debugPrint('DEMO_PATIENT_REALTIME_AND_ACK_PASS');
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
