import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/repositories/preview_care_repository.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/core/models/care_case.dart';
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
  testWidgets('patient table scrolls to room actions at larger text sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'staff', localPreview: true);
    await tester.pump();
    await store.refresh();
    await tester.pumpWidget(
      MaterialApp(
        home: FigmaWorkspace(store: store),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '담당 환자'));
    await tester.pumpAndSettle();
    final scroll = find
        .ancestor(
          of: find.byType(DataTable),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    expect(
      tester.widget<SingleChildScrollView>(scroll).scrollDirection,
      Axis.horizontal,
    );
    await tester.drag(scroll, const Offset(-2400, 0));
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('change-room-preview-a'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(RoomChangeDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
  test('room changes are allowed only before entry in every phase', () async {
    final repo = PreviewCareRepository(client)..previewRole = 'staff';
    for (final stage in CareStage.values) {
      var c = (await repo.cases()).single;
      expect(c.stage, stage);
      final destination = c.roomNumber == 6 ? 8 : 6;
      if (stage.canChangeRoom) {
        await repo.changeRoom(c, destination);
        expect((await repo.cases()).single.roomNumber, destination);
      } else {
        final count = (await repo.alerts()).length;
        await expectLater(repo.changeRoom(c, destination), throwsStateError);
        final after = (await repo.cases()).single;
        expect(after.roomNumber, c.roomNumber);
        expect(after.version, c.version);
        expect((await repo.alerts()).length, count);
      }
      c = (await repo.cases()).single;
      if (stage.next != null) await repo.update(c, stage: stage.next);
    }
  });
  testWidgets(
    'room label precedes button and entry disables detail, list and open dialog',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pumpWidget(DemoApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술실 현황'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
      await tester.pumpAndSettle();
      final button = find.widgetWithText(OutlinedButton, '수술방 변경');
      expect(find.text('현재 배정 · 4번 수술방'), findsOneWidget);
      expect(
        tester
            .getBottomLeft(find.byKey(const ValueKey('selected-patient-room')))
            .dy,
        lessThan(tester.getTopLeft(button).dy),
      );
      expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('destination-room')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('6번 수술방').last);
      await tester.pumpAndSettle();
      for (final stage in [
        CareStage.moving,
        CareStage.waiting,
        CareStage.entered,
      ]) {
        await store.repository.update(store.cases.single, stage: stage);
        await store.refresh();
        await tester.pumpAndSettle();
      }
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '변경하고 환자에게 반영'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<DropdownButtonFormField<int>>(
              find.byKey(const ValueKey('destination-room')),
            )
            .onChanged,
        isNull,
      );
      expect(store.cases.single.roomNumber, 4);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
      expect(find.text('입실 이후에는 수술방을 변경할 수 없습니다.'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, '담당 환자'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('change-room-preview-a')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'room numbers stay contiguous after repeated moves and match detail',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pump();
      await store.refresh();
      CareCase patient(String id, int room, int order) => CareCase.fromJson({
        'id': id,
        'display_name': '가상환자 $id',
        'room_number': room,
        'room_order': order,
        'stage': 'waiting',
        'version': 1,
        'patient_message': '가상 안내',
        'expected_min': '2026-10-21T01:00:00Z',
        'expected_max': '2026-10-21T01:30:00Z',
        'updated_at': '2026-10-21T00:00:00Z',
      });
      store.cases = [
        patient('B', 1, 2),
        patient('F', 6, 3),
        patient('A', 6, 2),
      ];
      await tester.pumpWidget(MaterialApp(home: FigmaWorkspace(store: store)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술실 현황'));
      await tester.pumpAndSettle();
      expect(find.text('1 · 가상환자 B'), findsOneWidget);
      expect(find.text('1 · 가상환자 A'), findsOneWidget);
      expect(find.text('2 · 가상환자 F'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('room-case-B')));
      await tester.pumpAndSettle();
      expect(find.text('1 · 가상환자 B'), findsOneWidget);
      expect(
        store.cases.first.roomOrder,
        2,
        reason: 'display renumbering must not rewrite DB sort keys',
      );
      // A moves out, B moves in: old keys 3/9 become visible positions 1/2.
      store.cases = [
        patient('B', 6, 9),
        patient('F', 6, 3),
        patient('A', 1, 10),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: FigmaWorkspace(key: const ValueKey('moved'), store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술실 현황'));
      await tester.pumpAndSettle();
      expect(find.text('1 · 가상환자 A'), findsOneWidget);
      expect(find.text('1 · 가상환자 F'), findsOneWidget);
      expect(find.text('2 · 가상환자 B'), findsOneWidget);
      // Tied legacy keys still have a deterministic order; unrelated rooms stay separate.
      store.cases = [
        patient('F', 6, 3),
        patient('B', 6, 3),
        patient('A', 1, 10),
      ];
      expect(store.casesInRoom(6).map((c) => c.id).toList(), ['B', 'F']);
      expect(store.roomPosition(store.cases.last), 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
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
      await tester.tap(find.text('수술실 현황'));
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
      await tester.tap(find.widgetWithText(TextButton, '담당 환자'));
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .ancestor(
              of: find.byType(DataTable),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
        const Offset(-1000, 0),
      );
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
      await tester.tap(find.text('안내').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('6번 수술방'), findsOneWidget);
      expect(find.text('수술방 변경'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
