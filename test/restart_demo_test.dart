import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/repositories/preview_care_repository.dart';
import 'package:gyeot/services/demo_store.dart';

void main() {
  late SupabaseClient client;
  setUp(
    () => client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());

  test(
    'restart requires demo staff and invalidates prior edits and receipts',
    () async {
      final repo = PreviewCareRepository(client);
      var c = (await repo.cases()).single;
      for (final role in ['patient', 'nurse', 'doctor']) {
        repo.previewRole = role;
        await expectLater(repo.restartDemo(c), throwsStateError);
      }
      repo.previewRole = 'staff';
      await repo.update(c, stage: CareStage.waiting, message: 'OLD');
      c = (await repo.cases()).single;
      repo.previewRole = 'patient';
      await repo.acknowledge(c);
      repo.previewRole = 'staff';
      await repo.restartDemo(c);
      final restarted = (await repo.cases()).single;
      expect(restarted.stage, CareStage.preparing);
      expect(restarted.version, c.version + 1);
      expect(restarted.message, isNot('OLD'));
      expect((await repo.alerts()), isEmpty);
      expect((await repo.receipts()), isEmpty);
      expect(
        restarted.surgeryMin,
        restarted.expectedMin.add(const Duration(hours: 1)),
      );
      expect(restarted.roundsMin!.isAfter(restarted.surgeryMax!), isTrue);
      await expectLater(repo.restartDemo(c), throwsStateError);
      await expectLater(
        repo.update(c, stage: CareStage.waiting),
        throwsStateError,
      );
      repo.previewRole = 'patient';
      await expectLater(repo.acknowledge(c), throwsStateError);
    },
  );

  testWidgets(
    'clinician restart confirms, cancellation preserves state, patient has no button',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pumpWidget(DemoApp(store: store));
      await tester.pumpAndSettle();
      expect(find.text('시연 처음부터 시작'), findsNothing);
      await store.enterPreview('staff');
      await tester.pumpAndSettle();
      await store.repository.update(
        store.cases.single,
        stage: CareStage.waiting,
      );
      await store.refresh();
      await tester.pumpAndSettle();
      final version = store.cases.single.version;
      await tester.tap(find.text('시연 처음부터 시작'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.cases.single.version, version);
      await tester.tap(find.text('시연 처음부터 시작'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('처음부터 시작'));
      await tester.pumpAndSettle();
      expect(store.cases.single.stage, CareStage.preparing);
      expect(store.cases.single.version, version + 1);
      expect(store.alerts, isEmpty);
      expect(store.role, 'staff');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
