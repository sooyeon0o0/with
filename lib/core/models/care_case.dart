enum CareStage {
  preparing('준비'),
  moving('이동'),
  waiting('대기'),
  entered('입실'),
  anesthesia('마취 준비'),
  surgery('수술 중'),
  recovery('회복'),
  ward('병실 복귀'),
  inpatient('입원 중'),
  discharged('퇴원');

  const CareStage(this.label);
  final String label;

  /// Stages a case moves through, in order. Matches the patient app's 9-step
  /// journey. [moving] is no longer used but stays so older rows still parse.
  static const flow = <CareStage>[
    preparing,
    waiting,
    entered,
    anesthesia,
    surgery,
    recovery,
    ward,
    inpatient,
    discharged,
  ];
  bool get canChangeRoom => switch (this) {
    preparing || moving || waiting => true,
    _ => false,
  };
  CareStage? get next {
    if (this == moving) return waiting;
    final i = flow.indexOf(this);
    return i == flow.length - 1 ? null : flow[i + 1];
  }

  bool mayAdvance(String role) => switch (next) {
    CareStage.waiting ||
    CareStage.entered ||
    CareStage.ward ||
    CareStage.inpatient ||
    CareStage.discharged => role == 'nurse',
    CareStage.anesthesia ||
    CareStage.surgery ||
    CareStage.recovery => role == 'doctor',
    _ => false,
  };
}

class CareCase {
  CareCase.fromJson(Map<String, dynamic> row)
    : id = row['id'] as String,
      name = row['display_name'] as String,
      stage = CareStage.values.byName(row['stage'] as String),
      version = row['version'] as int,
      roomNumber = row['room_number'] as int?,
      roomOrder = row['room_order'] as int?,
      sex = row['sex'] as String?,
      age = row['age'] as int?,
      departmentCode = row['department_code'] as String?,
      surgeonName = row['surgeon_name'] as String?,
      expectedMin = DateTime.parse(row['expected_min'] as String).toUtc(),
      expectedMax = DateTime.parse(row['expected_max'] as String).toUtc(),
      updatedAt = DateTime.parse(row['updated_at'] as String).toUtc(),
      message = row['patient_message'] as String,
      guidance = Map<String, String>.from(row['guidance'] as Map? ?? {}),
      surgeryMin = _date(row['surgery_min']),
      surgeryMax = _date(row['surgery_max']),
      roundsMin = _date(row['rounds_min']),
      roundsMax = _date(row['rounds_max']),
      meeting = row['meeting_message'] as String? ?? '확정 일정 없음';
  static DateTime? _date(dynamic value) =>
      value == null ? null : DateTime.parse(value as String).toUtc();
  final Map<String, String> guidance;
  final DateTime? surgeryMin, surgeryMax, roundsMin, roundsMax;
  final String meeting;
  final String id, name, message;
  final int? roomNumber, roomOrder, age;
  final String? sex, departmentCode, surgeonName;

  /// Short virtual patient number for screens (e.g. 'P-001'). The full id
  /// stays the data key; only the display is shortened.
  String get displayNo {
    if (id == 'preview-a') return 'P-001';
    final match = RegExp(
      r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}([0-9a-f]{12})$',
      caseSensitive: false,
    ).firstMatch(id);
    if (match == null) return id;
    final tail = match.group(1)!;
    return 'P-${tail.substring(tail.length - 3)}';
  }

  String get roomLabel => roomNumber == null ? '수술방 확인 중' : '$roomNumber번 수술방';
  String roomSummary({int? position}) => [
    if (position != null) '$position',
    name,
    if (sex != null && age != null) '$sex$age',
    ?departmentCode,
    ?surgeonName,
  ].join(' · ');
  final CareStage stage;
  final int version;
  final DateTime expectedMin, expectedMax, updatedAt;
}

String seoulTime(DateTime utc) {
  final t = utc.toUtc().add(const Duration(hours: 9));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.month}/${t.day} ${two(t.hour)}:${two(t.minute)}';
}
