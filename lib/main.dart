import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/demo_app.dart';
import 'services/demo_store.dart';
import 'services/secure_demo_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const preview = bool.fromEnvironment('DEMO_MODE', defaultValue: true);
  if (preview) {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_local_preview',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    // Web is the staff console; the Android app is the patient app.
    runApp(
      DemoApp(
        store: DemoStore(
          client,
          kIsWeb ? 'staff' : 'patient',
          localPreview: true,
          previewRoleSwitch: false,
        ),
      ),
    );
    return;
  }
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  const channel = String.fromEnvironment(
    'APP_CHANNEL',
    defaultValue: 'patient',
  );
  if (!url.startsWith('https://') ||
      !key.startsWith('sb_publishable_') ||
      !{'patient', 'staff'}.contains(channel)) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('연결 설정이 필요합니다. 배포 안내의 환경설정을 확인해 주세요.')),
        ),
      ),
    );
    return;
  }
  try {
    const cloudDemo = bool.fromEnvironment('CLOUD_DEMO');
    final rememberDemoDevice =
        cloudDemo &&
        (kIsWeb || defaultTargetPlatform == TargetPlatform.android);
    await Supabase.initialize(
      url: url,
      publishableKey: key,
      // Diagnostic label only; authorization remains server-side.
      headers: {
        'x-client-info':
            'gyeot/$channel-${kIsWeb ? 'web' : defaultTargetPlatform.name}/1',
      },
      // Demo sessions use Keystore on Android or WebCrypto on HTTPS/localhost.
      // Regular login mode continues to use memory-only sessions.
      authOptions: FlutterAuthClientOptions(
        persistSession: false,
        localStorage: rememberDemoDevice
            ? SecureDemoStorage('gyeot-demo-${Uri.parse(url).host}-$channel')
            : null,
      ),
    );
    assert(() {
      if (rememberDemoDevice) {
        debugPrint(
          'GYEOT_DEVICE_RESTORED=${Supabase.instance.client.auth.currentSession != null}',
        );
      }
      return true;
    }());
    if (cloudDemo && Supabase.instance.client.auth.currentSession == null) {
      await Supabase.instance.client.auth.signInAnonymously(
        data: {'demo_channel': channel},
      );
    }
    runApp(
      DemoApp(
        store: DemoStore(
          Supabase.instance.client,
          channel,
          previewRoleSwitch: false,
        ),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('연결을 시작하지 못했습니다. 설정과 네트워크를 확인해 주세요.')),
        ),
      ),
    );
  }
}
