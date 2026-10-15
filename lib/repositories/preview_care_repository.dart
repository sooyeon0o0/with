import '../core/models/care_case.dart';
import 'care_repository.dart';

/// Synthetic, in-memory data only. Never connects to Supabase.
class PreviewCareRepository extends CareRepository {
  PreviewCareRepository(super.client) {
    reset();
  }
  String previewRole = 'patient';
  late Map<String, dynamic> _row;
  int? _acknowledged;
  void reset() {
    final now = DateTime.now().toUtc();
    _row = {
      'id': 'preview-a',
      'display_name': '가상환자 A',
      'stage': 'preparing',
      'version': 1,
      'expected_min': now.add(const Duration(hours: 1)).toIso8601String(),
      'expected_max': now.add(const Duration(minutes: 90)).toIso8601String(),
      'updated_at': now.toIso8601String(),
      'patient_message': '수술 준비 중입니다. 의료진의 안내를 기다려 주세요.',
    };
    _acknowledged = null;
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
    if (!{'nurse', 'doctor'}.contains(previewRole)) {
      throw StateError('access denied');
    }
    if (stage != null &&
        stage != c.stage &&
        (stage != c.stage.next || !c.stage.mayAdvance(previewRole))) {
      throw StateError('invalid transition');
    }
    if (previewRole != 'doctor' &&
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
  }
}
