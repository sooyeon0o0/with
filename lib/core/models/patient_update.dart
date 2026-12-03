const guidanceLabels = <String, String>{
  'fasting': '금식 안내',
  'fasting_start': '금식 시작 시간',
  'water': '물 허용 여부',
  'patient_waiting_room': '환자 대기실',
  'guardian_waiting_room': '보호자 대기실',
  'pre_anesthesia_location': '마취 전 대기 장소',
  'medication': '복약 안내',
  'rounds': '회진 안내',
  'meeting': '면담 안내',
  'infusion': '수액 안내',
};

void validatePatientUpdate(
  String role,
  String kind,
  Map<String, dynamic> payload,
) {
  if (!{'nurse', 'doctor'}.contains(role)) throw StateError('access denied');
  if (kind == 'guidance') {
    if (payload.isEmpty ||
        payload.keys.any((k) => !guidanceLabels.containsKey(k)) ||
        payload.values.any((v) => v is! String || v.length > 500)) {
      throw const FormatException('invalid guidance');
    }
    if (payload.containsKey('water') &&
        !{'확인 중', '허용', '불허'}.contains(payload['water'])) {
      throw const FormatException('invalid water guidance');
    }
  } else if (kind == 'schedule') {
    if (role != 'doctor') throw StateError('doctor approval required');
    for (final prefix in ['surgery', 'rounds']) {
      final min = DateTime.parse(payload['${prefix}_min'] as String);
      final max = DateTime.parse(payload['${prefix}_max'] as String);
      if (min.isAfter(max)) throw const FormatException('invalid range');
    }
    if (payload['meeting'] is! String ||
        (payload['meeting'] as String).length > 500) {
      throw const FormatException('invalid meeting');
    }
  } else {
    throw const FormatException('unknown update');
  }
}
