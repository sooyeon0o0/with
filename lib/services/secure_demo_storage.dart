import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Android-only Cloud demo sessions. Permissions are still checked by the DB.
class SecureDemoStorage extends LocalStorage {
  const SecureDemoStorage(this.sessionKey);
  final String sessionKey;
  static const _storage = FlutterSecureStorage();

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: sessionKey);
  @override
  Future<String?> accessToken() => _storage.read(key: sessionKey);
  @override
  Future<void> persistSession(String value) =>
      _storage.write(key: sessionKey, value: value);
  @override
  Future<void> removePersistedSession() => _storage.delete(key: sessionKey);
}
