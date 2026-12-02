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
    expect(CareStage.ward.next, CareStage.inpatient);
    expect(CareStage.inpatient.next, CareStage.discharged);
    expect(CareStage.ward.mayAdvance('nurse'), isTrue);
    expect(CareStage.inpatient.mayAdvance('doctor'), isFalse);
    expect(CareStage.inpatient.mayAdvance('nurse'), isTrue);
    expect(CareStage.discharged.next, isNull);
  });
  test('Seoul time handles midnight independent of device timezone', () {
    expect(seoulTime(DateTime.parse('2026-10-15T16:30:00Z')), '10/16 01:30');
    expect(seoulTime(DateTime.parse('2026-12-31T16:00:00Z')), '1/1 01:00');
  });
}
