import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  Future<DemoStore> mount(
    WidgetTester tester,
    Map<String, String> guidance, {
    Size size = const Size(390, 842),
    double scale = 1,
    String screen = 'guidancePreop',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pump();
    await store.refresh();
    store.cases = [
      CareCase.fromJson({
        'id': 'preview-a',
        'display_name': '가상환자 A',
        'stage': 'waiting',
        'version': 1,
        'expected_min': '2026-11-26T05:00:00Z',
        'expected_max': '2026-11-26T05:30:00Z',
        'updated_at': '2026-11-26T04:00:00Z',
        'patient_message': '가상 대기 안내',
        'guidance': guidance,
      }),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'NotoSansKR'),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: PatientFrame(store: store, screen: screen, navigate: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
    return store;
  }

  for (final size in [const Size(390, 842), const Size(320, 640)]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('final preop guidance at $size scale $scale', (tester) async {
        await mount(tester, const {}, size: size, scale: scale);
        expect(find.text('금식 시간 확인 중'), findsOneWidget);
        expect(find.text('마취 전 대기 장소'), findsOneWidget);
        expect(find.text('수술방 안내'), findsOneWidget);
        expect(find.textContaining('마셔도 됩니다'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('registered guidance is shown without inventing permission', (
    tester,
  ) async {
    await mount(tester, const {
      'fasting_start': '11/26 08:00',
      'water': '담당 간호사에게 확인해 주세요',
      'pre_anesthesia_location': '가상 수술장 입구 · 호출 후 이동',
    });
    expect(find.text('11/26 08:00'), findsOneWidget);
    expect(find.text('담당 간호사에게 확인해 주세요'), findsOneWidget);
    expect(find.text('가상 수술장 입구 · 호출 후 이동'), findsOneWidget);
    expect(find.textContaining('마셔도 됩니다'), findsNothing);
  });

  testWidgets('legacy fasting text remains visible', (tester) async {
    await mount(tester, const {'fasting_start': '', 'fasting': '등록된 가상 금식 문구'});
    expect(find.text('등록된 가상 금식 문구'), findsOneWidget);
    expect(find.text('물 허용'), findsNothing);
  });

  testWidgets(
    'AI does not invent water permission or answer unknown questions as meeting time',
    (tester) async {
      await mount(tester, const {}, screen: 'patient');
      await tester.tap(find.text('AI 안내'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '물을 마셔도 되나요?');
      await tester.ensureVisible(find.text('전송'));
      await tester.tap(find.text('전송'));
      await tester.pumpAndSettle();
      expect(find.textContaining('아직 등록된 물 안내가 없어요'), findsOneWidget);
      expect(find.textContaining('마셔도 됩니다'), findsNothing);
      await tester.enterText(find.byType(TextField), '다른 질문');
      await tester.ensureVisible(find.text('전송'));
      await tester.tap(find.text('전송'));
      await tester.pumpAndSettle();
      expect(find.textContaining('등록된 안내에서 확인할 수 없는 질문'), findsOneWidget);
    },
  );
}
