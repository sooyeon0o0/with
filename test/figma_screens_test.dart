import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/app/demo_app.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/repositories/preview_care_repository.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/pages/figma_patient.dart';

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
  test('expected time range keeps dates across midnight and year boundary', () {
    expect(
      timeRange(
        DateTime.parse('2026-12-31T14:50:00Z'),
        DateTime.parse('2026-12-31T15:20:00Z'),
        now: DateTime.parse('2026-12-31T14:00:00Z'),
      ),
      '12/31 23:50–1/1 00:20',
    );
  });
  test(
    'guidance, schedules, delays and each phase emit correctly routed alerts',
    () async {
      final r = PreviewCareRepository(client);
      r.previewRole = 'nurse';
      var c = (await r.cases()).single;
      await r.publish(c, 'guidance', {'fasting': '가상 금식 변경'});
      expect((await r.cases()).single.guidance['fasting'], '가상 금식 변경');
      expect((await r.alerts()).first['screen'], 'guidance');
      c = (await r.cases()).single;
      await expectLater(r.publish(c, 'schedule', {}), throwsStateError);
      r.previewRole = 'doctor';
      final schedule = {
        'surgery_min': '2026-10-18T09:10:00Z',
        'surgery_max': '2026-10-18T09:30:00Z',
        'rounds_min': '2026-10-18T10:10:00Z',
        'rounds_max': '2026-10-18T10:30:00Z',
        'meeting': '가상 면담 확인 중',
      };
      await r.publish(c, 'schedule', schedule);
      expect((await r.alerts()).first['screen'], 'patientAfterSchedule');
      c = (await r.cases()).single;
      await expectLater(
        r.publish(c, 'schedule', {
          ...schedule,
          'surgery_max': '2026-10-18T08:00:00Z',
        }),
        throwsFormatException,
      );
      await r.update(c, shiftMinutes: 10, message: '승인된 가상 지연 안내');
      expect((await r.alerts()).first['screen'], 'patientDelay');
      for (final stage in CareStage.values.skip(1)) {
        c = (await r.cases()).single;
        r.previewRole = c.stage.mayAdvance('nurse') ? 'nurse' : 'doctor';
        await r.update(c, stage: stage);
        expect((await r.alerts()).first['screen'], 'surgery');
      }
      expect((await r.cases()).single.stage, CareStage.ward);
      r.previewRole = 'patient';
      await expectLater(
        r.publish((await r.cases()).single, 'guidance', {'fasting': 'x'}),
        throwsStateError,
      );
    },
  );
  for (final page in [
    'patient',
    'surgery',
    'recovery',
    'ward',
    'guidance',
    'patientDelay',
    'patientAfterSchedule',
    'patientAlerts',
  ]) {
    testWidgets('10/18 $page renders with local assets at 412x892', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'patient', localPreview: true);
      await tester.pump();
      await store.refresh();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'NotoSansKR'),
          home: Scaffold(
            body: PatientFrame(store: store, screen: page, navigate: (_) {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('이메일'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    });
  }
  testWidgets('nurse saves guidance and patient opens matching alert', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = DemoStore(client, 'staff', localPreview: true);
    await tester.pumpWidget(DemoApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가상환자 A · 준비 단계'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('금식·복약·회진·면담 안내'));
    await tester.pumpAndSettle();
    final field = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == '금식 안내',
    );
    await tester.enterText(field, '가상 금식 안내가 갱신되었어요');
    await tester.tap(find.text('저장하고 환자에게 반영'));
    await tester.pumpAndSettle();
    expect(store.cases.single.guidance['fasting'], '가상 금식 안내가 갱신되었어요');
    await tester.tap(find.text('환자 화면'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('알림'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('금식·복약·회진·면담 안내 갱신'));
    await tester.pumpAndSettle();
    expect(find.text('가상 금식 안내가 갱신되었어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
