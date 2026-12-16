import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/repositories/preview_care_repository.dart';

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() => client.dispose());
  test(
    'preview enforces roles, conflicting writes, and versioned acknowledgement',
    () async {
      final repo = PreviewCareRepository(client);
      final initial = (await repo.cases()).single;
      await expectLater(
        repo.update(initial, stage: CareStage.waiting),
        throwsStateError,
      );
      repo.previewRole = 'nurse';
      await repo.update(initial, stage: CareStage.waiting);
      await expectLater(
        repo.update(initial, stage: CareStage.waiting),
        throwsStateError,
      );
      final moved = (await repo.cases()).single;
      await expectLater(repo.update(moved, message: 'new'), throwsStateError);
      repo.previewRole = 'patient';
      await repo.acknowledge(moved);
      expect(
        (await repo.receipts()).single['acknowledged_version'],
        moved.version,
      );
      expect(await repo.notes(), isEmpty);
      repo.previewRole = 'doctor';
      await repo.update(moved, message: '새 가상 안내');
      expect((await repo.cases()).single.version, moved.version + 1);
      expect(
        (await repo.receipts()).single['acknowledged_version'],
        moved.version,
      );
    },
  );
  testWidgets('preview opens directly and switches roles without credentials', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('이메일'), findsNothing);
    expect(find.text('가상환자 A님, 안녕하세요'), findsOneWidget);
    await tester.tap(find.text('의료진 화면'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('수술실 현황'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
    await tester.pumpAndSettle();
    expect(find.text('대기 단계로 변경'), findsOneWidget);
    expect(store.role, 'staff');
    expect(find.text('의사 화면'), findsNothing);
    expect(find.text('간호사 화면'), findsNothing);
    expect(find.text('수술·회진 일정 변경'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '지연·알림'));
    await tester.pumpAndSettle();
    expect(find.text('예상시간 수정'), findsOneWidget);
    expect(find.text('지연 안내'), findsOneWidget);
    for (final stage in CareStage.flow.skip(1)) {
      final c = store.cases.single;
      expect(store.canAdvance(c.stage), isTrue);
      expect(find.text('${stage.label} 단계로 변경'), findsOneWidget);
      await store.repository.update(c, stage: stage);
      await store.refresh();
      await tester.pumpAndSettle();
    }
    expect(store.cases.single.stage, CareStage.discharged);
    expect(store.canAdvance(CareStage.discharged), isFalse);
    expect(find.text('퇴원 단계로 변경'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
