import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gyeot/main.dart' as app;
import 'package:gyeot/app/demo_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'periodic authorization refresh keeps patient view mounted',
    (tester) async {
      await app.main();
      await tester.pump();
      final store = tester.widget<DemoApp>(find.byType(DemoApp)).store;
      final readyDeadline = DateTime.now().add(const Duration(minutes: 2));
      while (!store.connected || store.cases.isEmpty) {
        if (DateTime.now().isAfter(readyDeadline)) {
          fail('Cloud connection timed out');
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
      }
      final uid = store.client.auth.currentUser!.id;
      var notifications = 0;
      var blankStates = 0;
      void observe() {
        notifications++;
        if (store.loading || store.cases.isEmpty || store.role == null) {
          blankStates++;
        }
      }

      store.addListener(observe);
      final deadline = DateTime.now().add(const Duration(seconds: 36));
      while (DateTime.now().isBefore(deadline)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
      }
      store.removeListener(observe);
      expect(
        notifications,
        greaterThan(0),
        reason: '30-second poll must actually complete',
      );
      expect(blankStates, 0);
      expect(store.client.auth.currentUser!.id, uid);
      expect(store.connected, isTrue);
      expect(store.error, isNull);
      expect(find.text('가상환자 A님, 안녕하세요'), findsOneWidget);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await binding.takeScreenshot('stable-patient');
      debugPrint(
        'DEMO_BACKGROUND_REFRESH_PASS notifications=$notifications blankStates=$blankStates',
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
