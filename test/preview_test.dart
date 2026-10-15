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
        repo.update(initial, stage: CareStage.moving),
        throwsStateError,
      );
      repo.previewRole = 'nurse';
      await repo.update(initial, stage: CareStage.moving);
      await expectLater(
        repo.update(initial, stage: CareStage.moving),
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
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('이메일'), findsNothing);
    expect(find.text('안내를 확인했어요'), findsOneWidget);
    await tester.tap(find.text('간호사 화면'));
    await tester.pumpAndSettle();
    expect(find.text('이동 단계로 변경'), findsOneWidget);
    expect(store.role, 'nurse');
    await tester.tap(find.text('의사 화면'));
    await tester.pumpAndSettle();
    expect(find.text('예상시간·환자 안내 수정'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
