import '../../core/models/care_case.dart';

/// A short line saying what an opened patient alert changed.
///
/// Alerts only store their screen and title, so the values come from the
/// case as it is now and are labelled "현재": a later change may have
/// replaced the value the alert was first sent for.
String alertChangeSummary(Map<String, dynamic> alert, CareCase c) {
  final title = alert['title'] as String? ?? '';
  if (title.contains('수술방')) {
    return '수술방이 바뀌었어요 · 현재 ${c.roomLabel}';
  }
  return switch (alert['screen']) {
    'surgery' => '진행 단계가 바뀌었어요 · 현재 ${c.stage.label}',
    'patientDelay' =>
      '입실 예상시간이 바뀌었어요 · 현재 ${_range(c.expectedMin, c.expectedMax)}',
    'patientAfterSchedule' =>
      '수술·회진 일정이 바뀌었어요 · 수술 ${_range(c.surgeryMin, c.surgeryMax)}'
          ' · 회진 ${_range(c.roundsMin, c.roundsMax)}',
    'guidance' => '금식·복약·회진·면담 안내가 갱신됐어요 · 아래에서 확인해 주세요',
    _ => '변경된 내용을 아래에서 확인해 주세요',
  };
}

String _clock(DateTime value) {
  final t = value.toUtc().add(const Duration(hours: 9));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}';
}

String _range(DateTime? first, DateTime? last) => first == null || last == null
    ? '재산정 중'
    : '${_clock(first)}–${_clock(last)}';
