import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/services/secure_demo_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'demo identity survives storage recreation and is removed on logout',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const original = SecureDemoStorage('test-project-patient');
      expect(await original.hasAccessToken(), isFalse);
      await original.persistSession('synthetic-session-placeholder');
      const restored = SecureDemoStorage('test-project-patient');
      expect(await restored.accessToken(), 'synthetic-session-placeholder');
      expect(
        await const SecureDemoStorage('other-project-patient').hasAccessToken(),
        isFalse,
      );
      expect(
        await const SecureDemoStorage('test-project-staff').hasAccessToken(),
        isFalse,
      );
      await restored.removePersistedSession();
      expect(await original.hasAccessToken(), isFalse);
      expect(await original.accessToken(), isNull);
    },
  );
}
