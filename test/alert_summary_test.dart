import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/core/models/care_case.dart';
import 'package:gyeot/ui/common/alert_summary.dart';

void main() {
  // 01:00Z = 10:00 KST.
  final c = CareCase.fromJson({
    'id': 'virtual-a',
    'display_name': '가상환자 A',
    'room_number': 6,
    'room_order': 1,
    'stage': 'waiting',
    'version': 3,
    'expected_min': '2026-12-17T01:00:00Z',
    'expected_max': '2026-12-17T02:30:00Z',
    'surgery_min': '2026-12-17T03:00:00Z',
    'surgery_max': '2026-12-17T04:00:00Z',
    'updated_at': '2026-12-17T00:00:00Z',
    'patient_message': '',
  });

  String summary(String screen, String title) =>
      alertChangeSummary({'screen': screen, 'title': title}, c);

  test('room change names the current room', () {
    expect(summary('surgery', '수술방 변경 안내'), '수술방이 바뀌었어요 · 현재 6번 수술방');
  });

  test('stage change names the current stage', () {
    expect(summary('surgery', '수술 진행 단계 변경'), '진행 단계가 바뀌었어요 · 현재 대기');
  });

  test('delay change shows the KST entry range', () {
    expect(
      summary('patientDelay', '입실 예상시간·지연 안내 변경'),
      '입실 예상시간이 바뀌었어요 · 현재 10:00–11:30',
    );
  });

  test('schedule change marks missing rounds as being recalculated', () {
    expect(
      summary('patientAfterSchedule', '수술·회진·면담 일정 변경'),
      '수술·회진 일정이 바뀌었어요 · 수술 12:00–13:00 · 회진 재산정 중',
    );
  });

  test('guidance and unknown alerts point to the content below', () {
    expect(summary('guidance', '환자 안내 갱신'), contains('안내가 갱신됐어요'));
    expect(summary('other', '기타'), '변경된 내용을 아래에서 확인해 주세요');
  });
}
