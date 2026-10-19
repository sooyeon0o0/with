import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gyeot/main.dart' as app;
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/core/models/care_case.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'web restart reaches Android without losing device approval',
    (tester) async {
      await app.main();
      await tester.pump();
      final store = tester.widget<DemoApp>(find.byType(DemoApp)).store;
      Future<void> until(bool Function() ready) async {
        final deadline = DateTime.now().add(const Duration(minutes: 5));
        while (!ready()) {
          if (DateTime.now().isAfter(deadline)) fail('Demo restart timed out');
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();
        }
      }

      await until(() => store.connected && store.cases.isNotEmpty);
      final uid = store.client.auth.currentUser!.id;
      final version = store.cases.single.version;
      debugPrint('DEMO_PATIENT_READY_FOR_RESTART version=$version');
      await until(
        () =>
            store.cases.isNotEmpty &&
            store.cases.single.version > version &&
            store.cases.single.stage == CareStage.preparing &&
            store.alerts.isEmpty &&
            store.acknowledgements.isEmpty,
      );
      expect(store.client.auth.currentUser!.id, uid);
      expect(store.connected, isTrue);
      expect(store.error, isNull);
      expect(store.cases.single.guidance['fasting'], '가상 금식 안내 확인 중');
      expect(
        store.cases.single.surgeryMin!.isAfter(store.cases.single.expectedMax),
        isTrue,
      );
      expect(
        store.cases.single.roundsMin!.isAfter(store.cases.single.surgeryMax!),
        isTrue,
      );
      expect(
        store.cases.single.expectedMax.difference(
          store.cases.single.expectedMin,
        ),
        const Duration(minutes: 30),
      );
      await tester.pumpAndSettle();
      expect(find.text('가상환자 A님, 안녕하세요'), findsOneWidget);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await binding.takeScreenshot('restart-patient');
      debugPrint('DEMO_PATIENT_RESTART_PASS');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
