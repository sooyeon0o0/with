import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/core/models/care_case.dart';

void main() {
  test('nurse and doctor transitions remain separate', () {
    expect(CareStage.preparing.mayAdvance('nurse'), isTrue);
    expect(CareStage.preparing.mayAdvance('doctor'), isFalse);
    expect(CareStage.entered.mayAdvance('doctor'), isTrue);
    expect(CareStage.entered.mayAdvance('nurse'), isFalse);
    for (final stage in CareStage.values) {
      expect(stage.mayAdvance('patient'), isFalse);
      expect(stage.mayAdvance('guardian'), isFalse);
    }
    // The clinician flow matches the 9-step patient journey (no 이동).
    expect(CareStage.flow, isNot(contains(CareStage.moving)));
    expect(CareStage.flow.length, 9);
    expect(CareStage.preparing.next, CareStage.waiting);
    expect(CareStage.moving.next, CareStage.waiting);
    expect(CareStage.ward.next, CareStage.inpatient);
    expect(CareStage.inpatient.next, CareStage.discharged);
    expect(CareStage.ward.mayAdvance('nurse'), isTrue);
    expect(CareStage.inpatient.mayAdvance('doctor'), isFalse);
    expect(CareStage.inpatient.mayAdvance('nurse'), isTrue);
    expect(CareStage.discharged.next, isNull);
  });
  test('screens show a short virtual number instead of the full id', () {
    CareCase at(String id) => CareCase.fromJson({
      'id': id,
      'display_name': '가상환자',
      'stage': 'preparing',
      'version': 1,
      'expected_min': '2026-12-16T01:00:00Z',
      'expected_max': '2026-12-16T01:30:00Z',
      'updated_at': '2026-12-16T00:00:00Z',
      'patient_message': '',
    });
    expect(at('10000000-0000-0000-0000-000000000001').displayNo, 'P-001');
    expect(at('10000000-0000-0000-0000-000000000008').displayNo, 'P-008');
    expect(at('preview-a').displayNo, 'P-001');
    expect(at('fixture-3').displayNo, 'fixture-3');
  });
  test('Seoul time handles midnight independent of device timezone', () {
    expect(seoulTime(DateTime.parse('2026-10-15T16:30:00Z')), '10/16 01:30');
    expect(seoulTime(DateTime.parse('2026-12-31T16:00:00Z')), '1/1 01:00');
  });
}
