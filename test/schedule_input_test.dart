import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/services/demo_store.dart';
import 'package:gyeot/ui/common/seoul_date_time_field.dart';
import 'package:gyeot/ui/pages/figma_workspace.dart';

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
  test(
    '24-hour input normalizes colons and preserves Seoul date boundaries',
    () {
      for (final input in ['2030', '20:30']) {
        expect(normalizeClockInput(input), '20:30');
      }
      expect(normalizeClockInput('930'), '09:30');
      expect(normalizeClockInput('0:5'), '00:05');
      for (final input in [
        '',
        '24:00',
        '12:60',
        '9999',
        'abc',
        '12::30',
        '12',
      ]) {
        expect(normalizeClockInput(input), isNull);
      }
      expect(
        parseSeoulScheduleInput('2027-01-01T0005'),
        DateTime.utc(2026, 12, 31, 15, 5),
      );
      expect(
        () => parseSeoulScheduleInput('2026-02-30T12:00'),
        throwsFormatException,
      );
    },
  );

  testWidgets('calendar, typing and dropdown share the same selected time', (
    tester,
  ) async {
    final controller = TextEditingController(text: '2026-10-20T20:30');
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: form,
            child: SeoulDateTimeField(controller: controller, label: '일정'),
          ),
        ),
      ),
    );
    final time = find.byType(TextFormField);
    await tester.enterText(time, '2345');
    expect(controller.text, '2026-10-20T23:45');
    await tester.tap(find.byTooltip('시·분 선택 열기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(time).enabled, isFalse);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('22').last);
    await tester.pumpAndSettle();
    expect(controller.text, '2026-10-20T22:45');
    await tester.tap(find.byType(DropdownButtonFormField<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('44').last);
    await tester.pumpAndSettle();
    expect(controller.text, '2026-10-20T22:44');
    await tester.tap(find.byTooltip('직접 입력으로 전환'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(time).enabled, isTrue);
    await tester.enterText(time, '25:99');
    expect(form.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('00:00~23:59로 입력해 주세요.'), findsOneWidget);
    await tester.enterText(time, '0:5');
    await tester.tap(find.text('2026-10-20'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('21').last);
    await tester.tap(find.text('선택'));
    await tester.pumpAndSettle();
    expect(controller.text, '2026-10-21T00:05');
    expect(form.currentState!.validate(), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets(
    'schedule dialog validates input and publishes UTC to the patient',
    (tester) async {
      tester.view.physicalSize = const Size(442, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = DemoStore(client, 'staff', localPreview: true);
      final repo = store.repository;
      await store.refresh();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PatientUpdateDialog(
                    store: store,
                    c: store.cases.single,
                    kind: 'schedule',
                  ),
                ),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      final firstField = find.descendant(
        of: find.byKey(const ValueKey('surgery_min')),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(firstField, '2460');
      await tester.tap(find.text('저장하고 환자에게 반영'));
      await tester.pumpAndSettle();
      expect(find.byType(PatientUpdateDialog), findsOneWidget);
      expect(await repo.alerts(), isEmpty);
      final before = store.cases.single;
      await tester.enterText(firstField, '0005');
      await tester.tap(find.text('저장하고 환자에게 반영'));
      await tester.pumpAndSettle();
      expect(find.byType(PatientUpdateDialog), findsNothing);
      final after = (await repo.cases()).single;
      final date = (before.surgeryMin ?? before.expectedMin).toUtc().add(
        const Duration(hours: 9),
      );
      expect(
        after.surgeryMin,
        DateTime.utc(
          date.year,
          date.month,
          date.day,
          0,
          5,
        ).subtract(const Duration(hours: 9)),
      );
      expect((await repo.alerts()).single['title'], '수술·회진 일정 변경');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
