import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/services/demo_store.dart';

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

  testWidgets('fixed staff demo shows no patient switch or patient preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(
      client,
      'staff',
      localPreview: true,
      previewRoleSwitch: false,
    );
    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();
    expect(store.role, 'staff');
    expect(find.text('오늘의 업무'), findsOneWidget);
    expect(find.text('환자 화면'), findsNothing);
    expect(find.text('의료진 화면'), findsNothing);
    expect(find.text('환자 앱 미리보기'), findsNothing);
    expect(find.text('가상환자 A님, 안녕하세요'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('fixed patient demo shows no staff switch', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(
      client,
      'patient',
      localPreview: true,
      previewRoleSwitch: false,
    );
    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();
    expect(store.role, 'patient');
    expect(find.text('가상환자 A님, 안녕하세요'), findsOneWidget);
    expect(find.text('의료진 화면'), findsNothing);
    expect(find.text('오늘의 업무'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
