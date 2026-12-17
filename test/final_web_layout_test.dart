import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/ui/pages/figma_workspace.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'NotoSansKR',
    )..addFont(rootBundle.load('assets/fonts/NotoSansKR.ttf'))).load();
  });
  testWidgets('final web sections render and navigate with current cases', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_test',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final store = DemoStore(client, 'staff', localPreview: true);
    await tester.pump();
    await store.refresh();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'NotoSansKR'),
        home: RepaintBoundary(
          key: const ValueKey('web-final-capture'),
          child: FigmaWorkspace(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('오늘의 업무'), findsOneWidget);

    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('CAPTURE_FIGMA')) return;
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('web-final-capture')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('docs/figma-final-20261216')
          ..createSync(recursive: true);
        await File(
          '${dir.path}/web-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('home');
    for (final entry in {
      'rooms': '수술실 현황',
      'list': '담당 환자',
      'schedule': '수술 일정',
      'approval': '문구 승인',
    }.entries) {
      await tester.tap(find.widgetWithText(TextButton, entry.value));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(entry.key);
    }
    await tester.tap(find.widgetWithText(TextButton, '담당 환자'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    // At 1440px the last column (수술방 변경) fits without being clipped.
    final changeRoom = tester.getRect(
      find.byKey(const ValueKey('change-room-preview-a')),
    );
    expect(changeRoom.right, lessThanOrEqualTo(1440 - 28));
    await tester.tap(find.widgetWithText(TextButton, '수술실 현황'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
    await tester.pumpAndSettle();
    expect(find.text('환자 상세'), findsOneWidget);
    expect(find.text('선택한 환자'), findsOneWidget);
    expect(find.text('진행 단계'), findsOneWidget);
    expect(find.text('수술·회진 일정'), findsOneWidget);
    for (final tab in ['진행·일정', '수술·입원', '지연·알림', '처방·수액']) {
      expect(find.widgetWithText(TextButton, tab), findsOneWidget);
    }
    expect(find.text('앱 공개 미리보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('detail');
    expect(find.text('지연·공개'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, '예상시간 수정'), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, '수술·입원'));
    await tester.pumpAndSettle();
    expect(find.text('담당의 방문·면담'), findsOneWidget);
    expect(find.text('가상 복약 안내 확인 중 · 투여 전'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '지연·알림'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, '예상시간 수정'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '지연 안내'), findsOneWidget);
    expect(find.text('지연 안내·공개'), findsOneWidget);
    expect(find.text('최근 알림'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('detail-delay');
    await tester.tap(find.widgetWithText(TextButton, '처방·수액'));
    await tester.pumpAndSettle();
    expect(find.text('처방·수액 안내'), findsOneWidget);
    expect(find.text('복약 안내'), findsOneWidget);
    expect(find.text('수액 안내'), findsOneWidget);
    expect(find.text('확인된 수액 안내 없음'), findsOneWidget);
    expect(find.text('담당의 방문·면담'), findsNothing);
    expect(find.text('처방·수액 안내 수정'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture('detail-rx');
    await tester.pumpWidget(const SizedBox());
    store.dispose();
    client.dispose();
  });

  for (final width in [1366.0, 1280.0, 1180.0, 1100.0]) {
    testWidgets('patient list last column stays on screen at $width px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final client = SupabaseClient(
        'https://example.supabase.co',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pump();
      await store.refresh();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: FigmaWorkspace(store: store),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '담당 환자'));
      await tester.pumpAndSettle();
      final button = tester.getRect(
        find.byKey(const ValueKey('change-room-preview-a')),
      );
      expect(button.right, lessThanOrEqualTo(width));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
      client.dispose();
    });
  }

  for (final width in [1280.0, 1100.0]) {
    testWidgets('every clinician page lays out at $width px', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final client = SupabaseClient(
        'https://example.supabase.co',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final store = DemoStore(client, 'staff', localPreview: true);
      await tester.pump();
      await store.refresh();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: FigmaWorkspace(store: store),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final page in ['수술실 현황', '담당 환자', '수술 일정', '문구 승인', '홈']) {
        await tester.tap(find.widgetWithText(TextButton, page));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: page);
        // Every time is 24-hour HH:mm, like the patient app.
        expect(
          find.textContaining(RegExp('오전|오후|\\d+시')),
          findsNothing,
          reason: page,
        );
      }
      await tester.tap(find.widgetWithText(TextButton, '수술실 현황'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
      await tester.pumpAndSettle();
      expect(find.text('환자 상세'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '환자 상세');
      // Narrow windows keep the final detail design, not the old compact one.
      for (final tab in ['진행·일정', '수술·입원', '지연·알림', '처방·수액']) {
        expect(find.widgetWithText(TextButton, tab), findsOneWidget);
      }
      expect(find.text('앱 공개 미리보기'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
      client.dispose();
    });
  }
}
