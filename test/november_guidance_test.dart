import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';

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

  CareCase example(Map<String, String> guidance, {String id = 'preview-a'}) =>
      CareCase.fromJson({
        'id': id,
        'display_name': '가상환자 A',
        'stage': 'waiting',
        'version': 1,
        'expected_min': '2026-11-26T05:00:00Z',
        'expected_max': '2026-11-26T05:30:00Z',
        'updated_at': '2026-11-26T04:00:00Z',
        'patient_message': '가상 대기 안내',
        'guidance': guidance,
      });

  Future<DemoStore> mount(
    WidgetTester tester, {
    Map<String, String> guidance = const {},
    Size size = const Size(390, 842),
    double scale = 1,
    String initial = 'guidanceDetails',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'patient', localPreview: true);
    await tester.pump();
    await store.refresh();
    store.cases = [example(guidance)];
    var screen = initial;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'NotoSansKR'),
        home: StatefulBuilder(
          builder: (context, change) => Scaffold(
            body: MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: RepaintBoundary(
                key: const ValueKey('november-capture'),
                child: ListenableBuilder(
                  listenable: store,
                  builder: (context, _) => PatientFrame(
                    store: store,
                    screen: screen,
                    navigate: (value) => change(() => screen = value),
                    now: DateTime.utc(2026, 11, 26, 4),
                  ),
                ),
              ),
            ),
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

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_FIGMA')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('november-capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('docs/figma-app-20261126')
        ..createSync(recursive: true);
      await File(
        '${dir.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final scale in [1.0, 1.5]) {
    for (final size in [const Size(390, 842), const Size(320, 640)]) {
      testWidgets(
        'November guidance, navigation and keyboard $size scale $scale',
        (tester) async {
          await mount(tester, size: size, scale: scale);
          expect(find.text('물 · 간호사 확인 중'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('마취 전 대기 장소'),
            150,
            scrollable: find.descendant(
              of: find.byKey(const ValueKey('november-guidance-scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.text('장소 · 간호사 확인 중'), findsWidgets);
          expect(find.text('오늘').hitTestable(), findsOneWidget);
          if (size.width == 390 && scale == 1) {
            await tester.drag(
              find.byKey(const ValueKey('november-guidance-scroll')),
              const Offset(0, 800),
            );
            await tester.pumpAndSettle();
            await capture(tester, 'guidance-november-large');
            await tester.tap(find.bySemanticsLabel('글씨 기본'));
            await tester.pumpAndSettle();
            await capture(tester, 'guidance-november-normal');
          }
          await tester.tap(find.text('AI 안내'));
          await tester.pumpAndSettle();
          expect(find.text('곁 AI'), findsOneWidget);
          await tester.tap(find.text('물은 마셔도 되나요?'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.textContaining('아직 등록된 안내가 없어요.'),
            180,
            scrollable: find.descendant(
              of: find.byKey(const ValueKey('november-guidance-chat-scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.textContaining('아직 등록된 안내가 없어요.'), findsOneWidget);
          expect(find.textContaining('마셔도 됩니다'), findsNothing);
          await tester.enterText(find.byType(TextField), '다른 질문');
          tester.view.viewInsets = const FakeViewPadding(bottom: 250);
          await tester.pumpAndSettle();
          expect(find.text('전송').hitTestable(), findsOneWidget);
          await tester.tap(find.text('전송'));
          await tester.pumpAndSettle();
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.textContaining('등록된 금식·물 안내와 대기 장소만'),
            150,
            scrollable: find.descendant(
              of: find.byKey(const ValueKey('november-guidance-chat-scroll')),
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.textContaining('등록된 금식·물 안내와 대기 장소만'), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (size.width == 390 && scale == 1) {
            await capture(tester, 'guidance-chat-november');
          }
          await tester.tap(find.byTooltip('오늘의 안내로 돌아가기'));
          await tester.pumpAndSettle();
          expect(find.text('오늘의 안내'), findsOneWidget);
        },
      );
    }
  }

  testWidgets(
    'registered guidance values remain authoritative and update with current case',
    (tester) async {
      final store = await mount(
        tester,
        guidance: {
          'fasting_start': '11/26 08:00',
          'water': '담당 간호사에게 확인해 주세요',
          'patient_waiting_room': '가상 2층 환자 대기실',
          'guardian_waiting_room': '가상 3층 보호자 대기실',
          'pre_anesthesia_location': '가상 수술장 입구 · 호출 후 이동',
        },
      );
      expect(find.text('시작 시간 · 11/26 08:00'), findsOneWidget);
      expect(find.text('물 · 담당 간호사에게 확인해 주세요'), findsOneWidget);
      await tester.tap(find.text('AI 안내'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('물은 마셔도 되나요?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('등록된 안내 · 담당 간호사에게 확인해 주세요'), findsOneWidget);
      final version = store.cases.single.version;
      store.cases = [
        example({'water': '의료진 재확인 중'}),
      ];
      store.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.textContaining('등록된 안내 · 의료진 재확인 중'), findsOneWidget);
      expect(find.textContaining('등록된 안내 · 담당 간호사에게 확인해 주세요'), findsNothing);
      expect(store.cases.single.version, version);
      store.cases = [];
      store.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('곁 AI'), findsNothing);
      expect(find.textContaining('등록된 안내 ·'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'legacy fasting is preserved without inventing a start time or water permission',
    (tester) async {
      await mount(
        tester,
        guidance: {'fasting_start': '', 'fasting': '등록된 가상 금식 문구'},
      );
      expect(find.text('등록된 가상 금식 문구'), findsOneWidget);
      expect(find.text('시작 시간 · 등록된 가상 금식 문구'), findsNothing);
      expect(find.text('물 · 간호사 확인 중'), findsOneWidget);
      await tester.tap(find.text('AI 안내'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('금식은 언제부터예요?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('등록된 안내 · 등록된 가상 금식 문구'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
