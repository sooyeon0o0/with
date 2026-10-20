import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:gyeot/main.dart' as app;
import 'package:gyeot/app/demo_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'web room change reaches the connected Android patient without refresh',
    (tester) async {
      await app.main();
      await tester.pump();
      final store = tester.widget<DemoApp>(find.byType(DemoApp)).store;
      Future<void> until(bool Function() ready) async {
        final end = DateTime.now().add(const Duration(minutes: 5));
        while (!ready()) {
          if (DateTime.now().isAfter(end)) {
            fail('Room Realtime timed out: ${store.error}');
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump();
        }
      }

      await until(
        () =>
            store.connected &&
            store.cases.length == 1 &&
            store.cases.single.roomNumber != null,
      );
      final original = store.cases.single.roomNumber!;
      final version = store.cases.single.version;
      debugPrint('ROOM_REALTIME_READY original=$original version=$version');
      await until(
        () =>
            store.cases.isNotEmpty && store.cases.single.roomNumber != original,
      );
      final changed = store.cases.single.roomNumber;
      expect(store.connected, isTrue);
      expect(find.text('배정 수술방 · $changed번 수술방'), findsOneWidget);
      expect(store.error, isNull);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await binding.takeScreenshot('room-changed-patient');
      debugPrint('ROOM_REALTIME_RECEIVED room=$changed');
      // A second web edit restores the original synthetic room after the test.
      await until(
        () =>
            store.cases.isNotEmpty && store.cases.single.roomNumber == original,
      );
      expect(find.text('배정 수술방 · $original번 수술방'), findsOneWidget);
      expect(store.error, isNull);
      debugPrint('ROOM_REALTIME_RESTORED_PASS room=$original');
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
