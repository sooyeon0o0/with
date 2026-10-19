// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/ui/pages/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  testWidgets(
    'patient timeline fits narrow screen and large text without staff memo',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient');
      store.name = '가상환자 A';
      store.role = 'patient';
      store.cases = [
        CareCase.fromJson({
          'id': 'synthetic-case',
          'display_name': '가상환자 A',
          'stage': 'preparing',
          'version': 1,
          'expected_min': '2026-10-15T01:00:00Z',
          'expected_max': '2026-10-15T01:30:00Z',
          'updated_at': '2026-10-15T00:00:00Z',
          'patient_message': '가상 시연 안내입니다.',
        }),
      ];
      store.notes = {'synthetic-case': 'INTERNAL_MUST_NOT_RENDER'};
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: Dashboard(store: store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('가상 시연 안내입니다.'), findsOneWidget);
      expect(find.textContaining('INTERNAL_MUST_NOT_RENDER'), findsNothing);
      expect(find.text('안내를 확인했어요'), findsOneWidget);
      expect(find.text('예상시간·환자 안내 수정'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
  for (final channel in ['patient', 'staff']) {
    testWidgets(
      '$channel login has validation and no role escalation selector',
      (tester) async {
        final store = DemoStore(client, channel);
        await tester.pumpWidget(DemoApp(store: store));
        await tester.pumpAndSettle();
        expect(
          find.text(channel == 'staff' ? '의료진 업무 공간' : '나의 수술·입원 여정'),
          findsOneWidget,
        );
        await tester.tap(find.text('로그인'));
        await tester.pumpAndSettle();
        expect(find.text('이메일을 입력해 주세요.'), findsOneWidget);
        expect(find.text('비밀번호를 입력해 주세요.'), findsOneWidget);
        expect(find.text('의사로 전환'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
