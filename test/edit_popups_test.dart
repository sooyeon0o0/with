import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/common/staff_modal.dart';
import 'package:gyeot/ui/pages/figma_workspace.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Figma `최종본 · 수정 팝업`: every edit button on 환자 상세 opens the
/// shared popup, which fits desktop and narrow windows with large text.
void main() {
  late SupabaseClient client;
  setUpAll(() async {
    await (FontLoader(
      'NotoSansKR',
    )..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'))).load();
  });
  setUp(() {
    client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() => client.dispose());

  Future<DemoStore> openDetail(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'staff', localPreview: true);
    await store.refresh();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'NotoSansKR'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: RepaintBoundary(
            key: const ValueKey('popup-capture'),
            child: child!,
          ),
        ),
        home: FigmaWorkspace(store: store),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('수술실 현황'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('room-case-preview-a')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
    await tester.pumpAndSettle();
    expect(find.text('환자 상세'), findsWidgets);
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('CAPTURE_FIGMA')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('popup-capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory('build/edit-popups')..createSync(recursive: true);
      await File(
        '${dir.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  /// Detail tab that holds each opener in the wide (tabbed) layout.
  const openerTabs = {
    'delay': '지연·알림',
    'guidance': '수술·입원',
    'schedule': '진행·일정',
  };
  final openers = <String, Finder Function(CareCase)>{
    'stage': (c) =>
        find.widgetWithText(FilledButton, '${c.stage.next!.label} 단계로 변경'),
    'delay': (_) => find.textContaining('예상시간 수정'),
    'guidance': (_) => find.text('환자 안내 갱신'),
    'schedule': (_) => find.text('수술·회진 일정 변경'),
    'room': (_) => find.text('수술방 변경'),
  };
  const titles = {
    'stage': '단계 변경',
    'delay': '예상시간 수정·지연 안내',
    'guidance': '환자 공개 안내 갱신',
    'schedule': '수술·회진 일정 변경',
    'room': '수술방 변경',
  };

  for (final (size, scale) in [
    (const Size(1440, 1024), 1.0),
    (const Size(1100, 760), 1.5),
  ]) {
    testWidgets(
      'every edit popup opens in the shared design at ${size.width}px x$scale',
      (tester) async {
        final store = await openDetail(tester, size, textScale: scale);
        for (final entry in openers.entries) {
          final tab = find.widgetWithText(
            TextButton,
            openerTabs[entry.key] ?? '',
          );
          if (tab.evaluate().isNotEmpty) {
            await tester.ensureVisible(tab);
            await tester.pumpAndSettle();
            await tester.tap(tab);
            await tester.pumpAndSettle();
          }
          final opener = entry.value(store.cases.single);
          await tester.ensureVisible(opener.first);
          await tester.pumpAndSettle();
          await tester.tap(opener.first);
          await tester.pumpAndSettle();
          expect(find.byType(StaffModal), findsOneWidget, reason: entry.key);
          expect(
            find.descendant(
              of: find.byType(StaffModal),
              matching: find.text(titles[entry.key]!),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('P-001'), findsWidgets);
          expect(tester.takeException(), isNull, reason: entry.key);
          if (scale == 1) await capture(tester, entry.key);
          await tester.tap(find.byTooltip('닫기'));
          await tester.pumpAndSettle();
          expect(find.byType(StaffModal), findsNothing);
        }
        await tester.pumpWidget(const SizedBox());
        store.dispose();
      },
    );
  }

  testWidgets('stage popup shows before/after and advances on confirm', (
    tester,
  ) async {
    final store = await openDetail(tester, const Size(1440, 1024));
    final before = store.cases.single.stage;
    final next = before.next!;
    await tester.tap(find.widgetWithText(FilledButton, '${next.label} 단계로 변경'));
    await tester.pumpAndSettle();
    expect(find.text('현재 단계'), findsOneWidget);
    expect(find.text('다음 단계'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(StaffModal),
        matching: find.widgetWithText(FilledButton, '${next.label} 단계로 변경'),
      ),
    );
    await tester.pumpAndSettle();
    expect(store.cases.single.stage, next);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets('delay popup previews the shifted range before saving', (
    tester,
  ) async {
    final store = await openDetail(tester, const Size(1440, 1024));
    final c = store.cases.single;
    await tester.tap(find.widgetWithText(TextButton, '지연·알림'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, '예상시간 수정'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shift-10')));
    await tester.pumpAndSettle();
    final chip = tester.widget<StaffChip>(
      find.byKey(const ValueKey('shift-10')),
    );
    expect(chip.selected, isTrue);
    await tester.tap(find.text('승인하고 저장'));
    await tester.pumpAndSettle();
    expect(find.byType(StaffModal), findsNothing);
    expect(
      store.cases.single.expectedMin,
      c.expectedMin.add(const Duration(minutes: 10)),
    );
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
