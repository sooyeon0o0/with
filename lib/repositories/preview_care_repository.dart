import '../core/models/care_case.dart';
import '../core/models/patient_update.dart';
import 'care_repository.dart';

/// Synthetic, in-memory data only. Never connects to Supabase.
class PreviewCareRepository extends CareRepository {
  PreviewCareRepository(super.client) {
    reset();
  }
  String previewRole = 'patient';
  @override
  Future<void> changeRoom(CareCase c, int roomNumber) async {
    _check(c);
    if (!{'nurse', 'doctor', 'staff'}.contains(previewRole)) {
      throw StateError('access denied');
    }
    if (!c.stage.canChangeRoom) {
      throw StateError('room change forbidden after entry');
    }
    final destination = (await rooms()).where(
      (r) => r['number'] == roomNumber && r['is_open'] == true,
    );
    if (destination.isEmpty) throw StateError('room unavailable');
    if (c.roomNumber == roomNumber) return;
    _row['room_number'] = roomNumber;
    _row['room_order'] = 1;
    _row['version'] = c.version + 1;
    _row['updated_at'] = DateTime.now().toUtc().toIso8601String();
    _alert('surgery', '수술방 변경 안내');
  }

  @override
  Future<List<Map<String, dynamic>>> rooms() async => [
    for (var n = 1; n <= 12; n++)
      {
        'number': n,
        'is_open': !{3, 7, 11}.contains(n),
        'is_cleaning': {2, 10}.contains(n),
      },
  ];
  late Map<String, dynamic> _row;
  int? _acknowledged;
  final List<Map<String, dynamic>> _alerts = [];
  final Set<String> _readAlerts = {};
  void reset({int version = 1}) {
    final now = DateTime.now().toUtc();
    final baseline = DateTime.fromMillisecondsSinceEpoch(
      (now.millisecondsSinceEpoch / 900000).ceil() * 900000,
      isUtc: true,
    );
    _row = {
      'id': 'preview-a',
      'display_name': '가상환자 A',
      'room_number': 4,
      'room_order': 1,
      'stage': 'preparing',
      'version': version,
      'expected_min': baseline.add(const Duration(hours: 1)).toIso8601String(),
      'expected_max': baseline
          .add(const Duration(minutes: 90))
          .toIso8601String(),
      'surgery_min': baseline.add(const Duration(hours: 2)).toIso8601String(),
      'surgery_max': baseline
          .add(const Duration(minutes: 150))
          .toIso8601String(),
      'rounds_min': baseline.add(const Duration(hours: 3)).toIso8601String(),
      'rounds_max': baseline
          .add(const Duration(minutes: 210))
          .toIso8601String(),
      'updated_at': now.toIso8601String(),
      'patient_message': '수술 준비 중입니다. 의료진의 안내를 기다려 주세요.',
    };
    _acknowledged = null;
    _alerts.clear();
    _readAlerts.clear();
    _row['guidance'] = {
      'fasting': '가상 금식 안내 확인 중',
      'medication': '가상 복약 안내 확인 중 · 투여 전',
      'rounds': '가상 회진 일정 확인 중',
      'meeting': '확정 일정 없음',
      'infusion': '확인된 수액 안내 없음',
    };
  }

  @override
  Future<void> restartDemo(CareCase c) async {
    _check(c);
    if (previewRole != 'staff') throw StateError('access denied');
    reset(version: c.version + 1);
  }

  void _alert(String screen, String title) {
    _alerts.insert(0, {
      'id': 'preview-${_row['version']}-${_alerts.length}',
      'case_id': _row['id'],
      'case_version': _row['version'],
      'screen': screen,
      'title': title,
      'created_at': _row['updated_at'],
    });
  }

  @override
  Future<List<Map<String, dynamic>>> alerts() async =>
      _alerts.map((a) => Map<String, dynamic>.of(a)).toList();
  @override
  Future<List<Map<String, dynamic>>> alertReads(List<String> alertIds) async =>
      previewRole == 'patient'
      ? [
          for (final id in _readAlerts.where(alertIds.contains))
            {'alert_id': id},
        ]
      : [];

  @override
  Future<void> markAlertRead(String alertId) async {
    if (previewRole != 'patient' ||
        !_alerts.any((a) => a['id'] == alertId && a['case_id'] == _row['id'])) {
      throw StateError('access denied');
    }
    _readAlerts.add(alertId);
  }

  @override
  Future<void> publish(
    CareCase c,
    String kind,
    Map<String, dynamic> payload,
  ) async {
    _check(c);
    validatePatientUpdate(
      previewRole == 'staff' ? 'doctor' : previewRole,
      kind,
      payload,
    );
    if (kind == 'guidance') {
      _row['guidance'] = {
        ...Map<String, dynamic>.from(_row['guidance'] as Map),
        ...payload,
      };
    } else {
      _row.addAll({
        for (final k in [
          'surgery_min',
          'surgery_max',
          'rounds_min',
          'rounds_max',
        ])
          k: payload[k],
        'meeting_message': payload['meeting'],
      });
    }
    _row['version'] = c.version + 1;
    _row['updated_at'] = DateTime.now().toUtc().toIso8601String();
    _alert(
      kind == 'guidance' ? 'guidance' : 'patientAfterSchedule',
      kind == 'guidance' ? '환자 안내 갱신' : '수술·회진 일정 변경',
    );
  }

  @override
  Future<List<CareCase>> cases() async => [CareCase.fromJson(Map.of(_row))];
  @override
  Future<List<Map<String, dynamic>>> receipts() async => _acknowledged == null
      ? []
      : [
          {'case_id': 'preview-a', 'acknowledged_version': _acknowledged},
        ];
  @override
  Future<List<Map<String, dynamic>>> notes() async => previewRole == 'patient'
      ? []
      : [
          {'case_id': 'preview-a', 'internal_note': '의료진 전용 가상 기록입니다.'},
        ];
  void _check(CareCase c) {
    if (c.id != _row['id'] || c.version != _row['version']) {
      throw StateError('conflict');
    }
  }

  @override
  Future<void> acknowledge(CareCase c) async {
    _check(c);
    if (previewRole != 'patient') throw StateError('access denied');
    _acknowledged = c.version;
  }

  @override
  Future<void> update(
    CareCase c, {
    CareStage? stage,
    int shiftMinutes = 0,
    String? message,
  }) async {
    _check(c);
    if (!{'nurse', 'doctor', 'staff'}.contains(previewRole)) {
      throw StateError('access denied');
    }
    if (stage != null &&
        stage != c.stage &&
        (stage != c.stage.next ||
            (previewRole != 'staff' && !c.stage.mayAdvance(previewRole)))) {
      throw StateError('invalid transition');
    }
    if (!{'doctor', 'staff'}.contains(previewRole) &&
        (shiftMinutes != 0 || (message != null && message != c.message))) {
      throw StateError('doctor approval required');
    }
    if (message != null && message.length > 500) {
      throw StateError('invalid message');
    }
    _row = {
      ..._row,
      'stage': (stage ?? c.stage).name,
      'version': c.version + 1,
      'expected_min': c.expectedMin
          .add(Duration(minutes: shiftMinutes))
          .toIso8601String(),
      'expected_max': c.expectedMax
          .add(Duration(minutes: shiftMinutes))
          .toIso8601String(),
      'patient_message': message ?? c.message,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (stage != null && stage != c.stage) {
      _alert('surgery', '진행 단계 · ${stage.label}');
    }
    if (shiftMinutes != 0 || (message != null && message != c.message)) {
      _alert('patientDelay', '입실 예상시간·지연 안내 변경');
    }
  }
}
