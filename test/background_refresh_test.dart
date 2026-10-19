import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gyeot/services/demo_store.dart';

class QuietChannel extends RealtimeChannel {
  QuietChannel(super.topic, super.socket);
  void Function(RealtimeSubscribeStatus, Object?)? status;
  @override
  RealtimeChannel subscribe([
    void Function(RealtimeSubscribeStatus, Object?)? callback,
    Duration? timeout,
  ]) {
    status = callback;
    return this;
  }
}

class TestClient extends SupabaseClient {
  TestClient(http.Client transport)
    : super(
        'https://example.supabase.co',
        'sb_publishable_test',
        httpClient: transport,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
  late QuietChannel quietChannel;
  int subscriptions = 0;
  @override
  RealtimeChannel channel(
    String name, {
    RealtimeChannelConfig opts = const RealtimeChannelConfig(),
  }) {
    subscriptions++;
    return quietChannel = QuietChannel(name, realtime);
  }

  @override
  Future<String> removeChannel(RealtimeChannel channel) async => 'ok';
}

void main() {
  const uid = '80000000-0000-0000-0000-000000000001';
  late TestClient client;
  late DemoStore store;
  Completer<void>? gate;
  late bool active, fail;
  late int version;
  setUp(() async {
    active = true;
    fail = false;
    version = 1;
    gate = null;
    final expiry = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    String part(Map<String, dynamic> value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final token =
        '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': uid, 'exp': expiry, 'role': 'authenticated'})}.synthetic';
    client = TestClient(
      MockClient((request) async {
        Object rows;
        if (request.url.path.contains('/auth/')) {
          rows = {
            'access_token': token,
            'refresh_token': 'synthetic-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'expires_at': expiry,
            'user': {
              'id': uid,
              'aud': 'authenticated',
              'is_anonymous': true,
              'app_metadata': {},
              'user_metadata': {},
              'created_at': '2026-10-19T00:00:00Z',
            },
          };
        } else if (request.url.path.endsWith('/profiles')) {
          final snapshot = active;
          await gate?.future;
          if (fail) return http.Response('{}', 503, request: request);
          rows = [
            {
              'id': uid,
              'role': 'patient',
              'active': snapshot,
              'display_name': '가상환자 A',
              'demo_staff': false,
            },
          ];
        } else if (request.url.path.endsWith('/care_cases')) {
          rows = [
            {
              'id': 'synthetic-a',
              'display_name': '가상환자 A',
              'stage': 'preparing',
              'version': version,
              'expected_min': '2026-10-19T01:00:00Z',
              'expected_max': '2026-10-19T01:30:00Z',
              'updated_at': '2026-10-19T00:00:00Z',
              'patient_message': '가상 안내',
            },
          ];
        } else {
          rows = [];
        }
        return http.Response(
          jsonEncode(rows),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await client.auth.signInAnonymously();
    store = DemoStore(client, 'patient');
    final ready = Completer<void>();
    store.addListener(() {
      if (store.role != null && !ready.isCompleted) ready.complete();
    });
    await ready.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () {
        throw StateError(
          'Fixture session=${store.signedIn} loading=${store.loading} error=${store.error}',
        );
      },
    );
  });
  tearDown(() async {
    store.dispose();
    await client.dispose();
  });

  test(
    'ordinary refresh keeps the current view until replacement is ready',
    () async {
      final transientStates = <bool>[];
      store.addListener(
        () => transientStates.add(store.loading || store.cases.isEmpty),
      );
      gate = Completer<void>();
      version = 2;
      final refresh = store.refresh();
      expect(store.loading, isFalse);
      expect(store.cases.single.version, 1);
      gate!.complete();
      await refresh;
      expect(store.cases.single.version, 2);
      expect(transientStates, isNotEmpty);
      expect(transientStates, everyElement(isFalse));
    },
  );

  test(
    'permission invalidation clears immediately and stale success cannot restore data',
    () async {
      gate = Completer<void>();
      final old = store.refresh();
      await Future<void>.delayed(Duration.zero);
      active = false;
      final revoked = store.refresh(invalidate: true);
      expect(store.cases, isEmpty);
      expect(store.role, isNull);
      gate!.complete();
      await Future.wait([old, revoked]);
      expect(store.cases, isEmpty);
      expect(store.role, isNull);
      expect(store.error, isNotNull);
    },
  );

  test('failed revalidation hides cached data', () async {
    fail = true;
    await store.refresh();
    expect(store.cases, isEmpty);
    expect(store.notes, isEmpty);
    expect(store.error, isNotNull);
  });

  test(
    'connected resume does not resubscribe; disconnect rejects in-flight data',
    () async {
      store.connected = true;
      final subscriptions = client.subscriptions;
      await store.reconnect();
      expect(client.subscriptions, subscriptions);
      expect(store.cases, isNotEmpty);
      gate = Completer<void>();
      final pending = store.refresh();
      client.quietChannel.status!(RealtimeSubscribeStatus.channelError, null);
      expect(store.cases, isEmpty);
      gate!.complete();
      await pending;
      expect(store.cases, isEmpty);
      expect(store.connected, isFalse);
    },
  );
}
