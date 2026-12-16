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
      await r.publish(c, 'guidance', {
        'fasting_start': '가상 22:00',
        'water': '불허',
        'patient_waiting_room': '가상 1층 대기실',
        'guardian_waiting_room': '가상 2층 보호자 대기실',
        'pre_anesthesia_location': '가상 수술 전 대기구역',
      });
      c = (await r.cases()).single;
      expect(c.guidance['water'], '불허');
      expect(c.guidance['guardian_waiting_room'], '가상 2층 보호자 대기실');
      await expectLater(
        r.publish(c, 'guidance', {'water': '임의값'}),
        throwsFormatException,
      );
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
      for (final stage in CareStage.flow.skip(1)) {
        c = (await r.cases()).single;
        r.previewRole = c.stage.mayAdvance('nurse') ? 'nurse' : 'doctor';
        await r.update(c, stage: stage);
        expect((await r.alerts()).first['screen'], 'surgery');
      }
      expect((await r.cases()).single.stage, CareStage.discharged);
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
    await tester.tap(find.text('수술실 현황'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-case-preview-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '수술·입원'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('환자 안내 갱신'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('field-fasting'));
    await tester.enterText(field, '가상 금식 안내가 갱신되었어요');
    await tester.tap(find.text('저장하고 환자에게 반영'));
    await tester.pumpAndSettle();
    expect(store.cases.single.guidance['fasting'], '가상 금식 안내가 갱신되었어요');
    await tester.tap(find.text('환자 화면'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('읽지 않은 알림'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('환자 안내 갱신'));
    await tester.pumpAndSettle();
    expect(find.text('가상 금식 안내가 갱신되었어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'eight cases stay in their assigned rooms and selection opens the correct case',
    (tester) async {
      tester.view.physicalSize = const Size(1800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      await store.refresh();
      final rooms = [1, 1, 2, 5, 5, 6, 8, 9];
      final stages = [
        'recovery',
        'surgery',
        'waiting',
        'recovery',
        'waiting',
        'surgery',
        'waiting',
        'recovery',
      ];
      store.cases = [
        for (var i = 0; i < 8; i++)
          CareCase.fromJson({
            'id': 'fixture-$i',
            'display_name': '가상환자 ${String.fromCharCode(65 + i)}',
            'stage': stages[i],
            'room_number': rooms[i],
            'room_order': i == 1 || i == 4 ? 2 : 1,
            'sex': 'F',
            'age': 45,
            'department_code': 'D1',
            'surgeon_name': '가상의사 A',
            'version': 1,
            'expected_min': '2026-10-20T01:00:00Z',
            'expected_max': '2026-10-20T01:30:00Z',
            'updated_at': '2026-10-20T00:00:00Z',
            'patient_message': '가상 시연 안내',
          }),
      ];
      await tester.pumpWidget(DemoApp(store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('수술실 현황'));
      await tester.pumpAndSettle();
      expect(find.text('8건'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('operating-room-${rooms[i]}')),
            matching: find.byKey(ValueKey('room-case-fixture-$i')),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('operating-room-4')),
          matching: find.text('오늘 일정 없음'),
        ),
        findsOneWidget,
      );
      expect(find.text('미개설'), findsNWidgets(3));
      final target = find.byKey(const ValueKey('room-case-fixture-7'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.text('가상환자 H'), findsWidgets);
      expect(find.text('9번 수술방'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
