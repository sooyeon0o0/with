import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/repositories/preview_care_repository.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_workspace.dart';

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
    'room change preserves case details, enforces roles and stale versions',
    () async {
      final repo = PreviewCareRepository(client);
      final before = (await repo.cases()).single;
      await expectLater(repo.changeRoom(before, 6), throwsStateError);
      repo.previewRole = 'nurse';
      await expectLater(repo.changeRoom(before, 3), throwsStateError);
      await repo.changeRoom(before, 6);
      final after = (await repo.cases()).single;
      expect(after.roomNumber, 6);
      expect(after.version, before.version + 1);
      expect(after.stage, before.stage);
      expect(after.message, before.message);
      expect(after.expectedMin, before.expectedMin);
      expect((await repo.alerts()).single['title'], '수술방 변경 안내');
      await expectLater(repo.changeRoom(before, 8), throwsStateError);
      await repo.changeRoom(after, 6);
      expect((await repo.cases()).single.version, after.version);
      expect((await repo.alerts()).length, 1);
    },
  );
  testWidgets(
    'clinician changes a room and patient view immediately shows the assignment',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pumpWidget(DemoApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술방 변경'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(store.cases.single.roomNumber, 4);
      tester.view.physicalSize = const Size(442, 751);
      await tester.pumpAndSettle();
      expect(find.text('수술방 변경').hitTestable(), findsOneWidget);
      await tester.tap(find.text('수술방 변경'));
      await tester.pumpAndSettle();
      expect(find.byType(RoomChangeDialog), findsOneWidget);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1440, 1100);
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술 환자 목록'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('change-room-preview-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('destination-room')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('6번 수술방').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('변경하고 환자에게 반영'));
      await tester.pumpAndSettle();
      expect(store.cases.single.roomNumber, 6);
      await store.enterPreview('patient');
      await tester.pumpAndSettle();
      expect(find.text('배정 수술방 · 6번 수술방'), findsOneWidget);
      expect(find.text('수술방 변경'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
