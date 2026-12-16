import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/models/care_case.dart';
import '../repositories/care_repository.dart';
import '../repositories/preview_care_repository.dart';

class DemoStore extends ChangeNotifier {
  DemoStore(
    this.client,
    this.channel, {
    this.localPreview = false,
    this.previewRoleSwitch = true,
  }) : repository = localPreview
           ? PreviewCareRepository(client)
           : CareRepository(client) {
    if (localPreview) {
      enterPreview(channel == 'staff' ? 'staff' : 'patient');
      return;
    }
    _auth = client.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.tokenRefreshed) {
        unawaited(refresh());
      } else {
        unawaited(_bind());
      }
    });
    unawaited(_bind());
  }
  final SupabaseClient client;
  String channel;
  final bool localPreview;

  /// Local demo only: whether one screen may switch between the patient and
  /// staff views. The shipped entry point turns this off so the web shows
  /// only the staff screen and the Android app only the patient screen.
  final bool previewRoleSwitch;
  String get editingRole =>
      localPreview && role == 'staff' ? 'doctor' : role ?? '';
  bool canAdvance(CareStage stage, {String? caseId}) =>
      localPreview && role == 'staff'
      ? stage.next != null
      : approvedDemoStaff && caseId == '10000000-0000-0000-0000-000000000001'
      ? stage.next != null
      : stage.mayAdvance(role ?? '');
  Future<void> enterPreview(String selectedRole) async {
    if (!localPreview || !{'patient', 'staff'}.contains(selectedRole)) {
      return;
    }
    (repository as PreviewCareRepository).previewRole = selectedRole;
    if (role != selectedRole) _clear();
    role = selectedRole;
    channel = selectedRole == 'patient' ? 'patient' : 'staff';
    name = selectedRole == 'patient' ? '가상환자 A' : '가상의료진';
    await refresh();
  }

  bool canRestartDemo(CareCase c) =>
      channel == 'staff' &&
      ((localPreview && role == 'staff') ||
          (approvedDemoStaff &&
              c.id == '10000000-0000-0000-0000-000000000001'));

  Future<bool> restartDemo(CareCase c) async {
    if (busy || !canRestartDemo(c)) return false;
    await save(() => repository.restartDemo(c));
    return error == null;
  }

  final CareRepository repository;
  StreamSubscription<AuthState>? _auth;
  RealtimeChannel? _realtime;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;
  bool loading = false, busy = false, connected = false;
  String? error, role, name;
  String? pendingDeviceId;
  bool approvedDemoStaff = false;
  List<CareCase> cases = [];
  List<CareCase> casesInRoom(int? roomNumber) =>
      cases.where((c) => c.roomNumber == roomNumber).toList()..sort((a, b) {
        final order = (a.roomOrder ?? 0).compareTo(b.roomOrder ?? 0);
        return order == 0 ? a.id.compareTo(b.id) : order;
      });
  int? roomPosition(CareCase c) {
    if (c.roomNumber == null) return null;
    final index = casesInRoom(c.roomNumber).indexWhere((row) => row.id == c.id);
    return index < 0 ? null : index + 1;
  }

  List<Map<String, dynamic>> rooms = [];
  Map<String, int> acknowledgements = {};
  Map<String, String> notes = {};
  List<Map<String, dynamic>> alerts = [];
  Set<String> readAlertIds = {};
  String? alertReadError;
  int _accessEpoch = 0;
  final Map<String, Future<bool>> _readingAlerts = {};
  bool isAlertUnread(Map<String, dynamic> alert) =>
      !readAlertIds.contains(alert['id']);
  bool hasUnreadAlerts(String caseId) =>
      alerts.any((alert) => alert['case_id'] == caseId && isAlertUnread(alert));
  bool get signedIn => localPreview || client.auth.currentSession != null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _clear() {
    ++_accessEpoch;
    readAlertIds = {};
    alertReadError = null;
    _readingAlerts.clear();
    pendingDeviceId = null;
    approvedDemoStaff = false;
    cases = [];
    rooms = [];
    notes = {};
    alerts = [];
    acknowledgements = {};
    role = null;
    name = null;
  }

  Future<void> _bind() async {
    final binding = ++_generation;
    _timer?.cancel();
    final old = _realtime;
    _realtime = null;
    connected = false;
    loading = signedIn;
    error = null;
    _clear();
    _notify();
    if (old != null) await client.removeChannel(old);
    if (_disposed || binding != _generation || !signedIn) return;
    final realtime = client.channel('care-${client.auth.currentUser!.id}');
    _realtime = realtime;
    for (final table in [
      'care_cases',
      'patient_receipts',
      'care_assignments',
      'demo_patient_devices',
      'profiles',
      'patient_alerts',
      'patient_alert_reads',
      'operating_rooms',
    ]) {
      realtime.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) {
          if (identical(_realtime, realtime)) {
            unawaited(
              refresh(
                invalidate:
                    table == 'profiles' ||
                    table == 'care_assignments' ||
                    table == 'demo_patient_devices',
              ),
            );
          }
        },
      );
    }
    realtime.subscribe((status, _) {
      if (_disposed || !identical(_realtime, realtime)) return;
      connected = status == RealtimeSubscribeStatus.subscribed;
      if (connected) {
        unawaited(refresh());
      } else {
        ++_generation;
        _clear();
        loading = false;
        error = '연결이 끊겼습니다. 다시 연결해 주세요.';
        _notify();
      }
    });
    // Revalidate revocation even if a Realtime event was missed.
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(refresh()),
    );
    await refresh();
  }

  Future<void> reconnect() => localPreview || connected ? refresh() : _bind();

  Future<void> refresh({bool invalidate = false}) async {
    if (localPreview) {
      final generation = ++_generation;
      final rows = await repository.cases();
      final roomRows = channel == 'staff'
          ? await repository.rooms()
          : <Map<String, dynamic>>[];
      final receipts = await repository.receipts();
      final updates = await repository.alerts();
      final reads = await repository.alertReads([
        for (final a in updates) a['id'] as String,
      ]);
      final staffNotes = await repository.notes();
      if (_disposed || generation != _generation) return;
      cases = rows;
      rooms = roomRows;
      alerts = updates;
      readAlertIds = {for (final r in reads) r['alert_id'] as String};
      acknowledgements = {
        for (final r in receipts)
          r['case_id'] as String: r['acknowledged_version'] as int,
      };
      notes = {
        for (final n in staffNotes)
          n['case_id'] as String: n['internal_note'] as String,
      };
      error = null;
      loading = false;
      _notify();
      return;
    }
    if (_disposed || !signedIn) return;
    final generation = ++_generation;
    final uid = client.auth.currentUser!.id;
    // Keep the current authorized view during ordinary polls/data changes.
    // Permission changes, auth switches and disconnections still clear it.
    if (invalidate) _clear();
    loading = role == null;
    error = null;
    if (loading) _notify();
    try {
      final profile = await client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (profile == null || profile['active'] != true) {
        if (profile == null && client.auth.currentUser?.isAnonymous == true) {
          if (_disposed ||
              generation != _generation ||
              client.auth.currentUser?.id != uid) {
            return;
          }
          _clear();
          pendingDeviceId = uid;
          error = '이 시연 기기의 연결 승인이 필요합니다.';
          return;
        }
        throw StateError('access');
      }
      final userRole = profile['role'] as String;
      if (!(channel == 'patient'
          ? userRole == 'patient'
          : {'doctor', 'nurse'}.contains(userRole))) {
        throw StateError('channel');
      }
      final rows = await repository.cases();
      final roomRows = channel == 'staff'
          ? await repository.rooms()
          : <Map<String, dynamic>>[];
      final receipts = await repository.receipts();
      final updates = await repository.alerts();
      final reads = await repository.alertReads([
        for (final a in updates) a['id'] as String,
      ]);
      final staffNotes = channel == 'staff'
          ? await repository.notes()
          : <Map<String, dynamic>>[];
      if (_disposed ||
          generation != _generation ||
          client.auth.currentUser?.id != uid) {
        return;
      }
      role = userRole;
      approvedDemoStaff = userRole == 'doctor' && profile['demo_staff'] == true;
      name = profile['display_name'] as String;
      cases = rows;
      rooms = roomRows;
      alerts = updates;
      readAlertIds = {for (final r in reads) r['alert_id'] as String};
      acknowledgements = {
        for (final r in receipts)
          r['case_id'] as String: r['acknowledged_version'] as int,
      };
      notes = {
        for (final n in staffNotes)
          n['case_id'] as String: n['internal_note'] as String,
      };
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _clear();
      error = '정보를 불러오지 못했습니다. 계정 권한과 연결을 확인해 주세요.';
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  Future<bool> markAlertRead(Map<String, dynamic> alert) {
    final id = alert['id'];
    final caseId = alert['case_id'];
    if (_disposed ||
        channel != 'patient' ||
        role != 'patient' ||
        loading ||
        error != null ||
        id is! String ||
        !cases.any((c) => c.id == caseId) ||
        !alerts.any((a) => a['id'] == id && a['case_id'] == caseId) ||
        !{
          'surgery',
          'guidance',
          'patientDelay',
          'patientAfterSchedule',
        }.contains(alert['screen'])) {
      return Future.value(false);
    }
    if (!isAlertUnread(alert)) return Future.value(true);
    return _readingAlerts[id] ??= _saveAlertRead(id);
  }

  Future<bool> _saveAlertRead(String id) async {
    final epoch = _accessEpoch;
    final uid = client.auth.currentUser?.id;
    bool current() =>
        !_disposed &&
        epoch == _accessEpoch &&
        uid == client.auth.currentUser?.id &&
        role == 'patient' &&
        channel == 'patient';
    alertReadError = null;
    try {
      await repository.markAlertRead(id).timeout(const Duration(seconds: 10));
      if (!current()) return false;
      // Read server truth after the commit; supersede polls started before it.
      await refresh();
      return current() && readAlertIds.contains(id);
    } catch (failure) {
      if (!current()) return false;
      if (failure is PostgrestException && failure.code == '42501') {
        await refresh(invalidate: true);
      } else {
        alertReadError = '읽음 상태를 저장하지 못했어요. 연결을 확인한 뒤 다시 시도해 주세요.';
      }
      return false;
    } finally {
      if (current()) {
        _readingAlerts.remove(id);
        _notify();
      }
    }
  }

  Future<void> login(String email, String password) async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      error = '로그인하지 못했습니다. 이메일과 비밀번호를 확인해 주세요.';
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> logout() async {
    ++_generation;
    _clear();
    loading = false;
    error = null;
    _notify();
    try {
      await client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      error = '로그아웃을 완료하지 못했습니다. 다시 시도해 주세요.';
      _notify();
    }
  }

  Future<void> save(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    String? failure;
    try {
      await action();
    } catch (_) {
      failure = '저장하지 못했습니다. 권한 또는 다른 변경을 확인한 뒤 다시 시도해 주세요.';
    }
    await refresh();
    error = failure ?? error;
    busy = false;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _timer?.cancel();
    unawaited(_auth?.cancel());
    if (_realtime != null) unawaited(client.removeChannel(_realtime!));
    super.dispose();
  }
}
