import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/models/care_case.dart';

class CareRepository {
  CareRepository(this.client);
  final SupabaseClient client;

  Future<List<CareCase>> cases() async {
    final rows = await client.from('care_cases').select().order('scheduled_at');
    return rows.map(CareCase.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> receipts() =>
      client.from('patient_receipts').select();
  Future<List<Map<String, dynamic>>> notes() =>
      client.from('staff_notes').select();

  Future<void> acknowledge(CareCase c) => client.rpc(
    'acknowledge_care',
    params: {'p_case_id': c.id, 'p_version': c.version},
  );
  Future<void> update(
    CareCase c, {
    CareStage? stage,
    int shiftMinutes = 0,
    String? message,
  }) => client.rpc(
    'update_care_case',
    params: {
      'p_case_id': c.id,
      'p_version': c.version,
      'p_stage': (stage ?? c.stage).name,
      'p_expected_min': c.expectedMin
          .add(Duration(minutes: shiftMinutes))
          .toIso8601String(),
      'p_expected_max': c.expectedMax
          .add(Duration(minutes: shiftMinutes))
          .toIso8601String(),
      'p_message': message ?? c.message,
    },
  );
}
