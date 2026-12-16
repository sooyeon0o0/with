import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 안내 tab → each detail screen → header back arrow returns to 안내.
void main() {
  late SupabaseClient client;
  setUpAll(() async {
    await (FontLoader(
      'NotoSansKR',
    )..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'))).load();
  });
  setUp(
    () => client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    ),
  );
  tearDown(() => client.dispose());

  for (final (size, scale) in [
    (const Size(412, 892), 1.0),
    (const Size(320, 640), 1.5),
  ]) {
    testWidgets('guidance details return to 안내 at ${size.width}px x$scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await store.refresh();
      var page = 'guidanceOverview';
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: StatefulBuilder(
            builder: (context, change) => Scaffold(
              body: ListenableBuilder(
                listenable: store,
                builder: (context, _) => PatientFrame(
                  store: store,
                  screen: page,
                  navigate: (s) => change(() => page = s),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final back = find.bySemanticsLabel('안내 목록으로 돌아가기');
      expect(back, findsNothing);
      for (final (tile, detail) in [
        ('수술방 · 보호자 대기', 'guidanceSurgeryWard'),
        ('수술 전 준비', 'guidancePreop'),
        ('회복실 · 면회', 'guidanceRecovery'),
        ('입원 · 퇴원', 'guidanceInpatient'),
      ]) {
        await tester.ensureVisible(find.text(tile).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(tile).first);
        await tester.pumpAndSettle();
        expect(page, detail);
        expect(back, findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(page, 'guidanceOverview');
        expect(back, findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }
}
