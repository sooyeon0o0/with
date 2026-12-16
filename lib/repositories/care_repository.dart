import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/models/care_case.dart';

class CareRepository {
  CareRepository(this.client);
  final SupabaseClient client;

  Future<void> changeRoom(CareCase c, int roomNumber) => client.rpc(
    'change_care_room',
    params: {
      'p_case_id': c.id,
      'p_version': c.version,
      'p_room_number': roomNumber,
    },
  );

  Future<List<Map<String, dynamic>>> rooms() async =>
      await client.from('operating_rooms').select().order('number');

  Future<void> restartDemo(CareCase c) => client.rpc(
    'restart_demo',
    params: {'p_case_id': c.id, 'p_version': c.version},
  );

  Future<List<Map<String, dynamic>>> alerts() => client
      .from('patient_alerts')
      .select()
      .order('created_at', ascending: false)
      .limit(100);
  Future<List<Map<String, dynamic>>> alertReads(List<String> alertIds) =>
      alertIds.isEmpty
      ? Future.value([])
      : client
            .from('patient_alert_reads')
            .select('alert_id')
            .inFilter('alert_id', alertIds);

  Future<void> markAlertRead(String alertId) =>
      client.rpc('mark_patient_alert_read', params: {'p_alert_id': alertId});
  Future<void> publish(CareCase c, String kind, Map<String, dynamic> payload) =>
      client.rpc(
        'publish_patient_update',
        params: {
          'p_case_id': c.id,
          'p_version': c.version,
          'p_kind': kind,
          'p_payload': payload,
        },
      );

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
