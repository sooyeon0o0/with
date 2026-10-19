import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/demo_app.dart';
import 'services/demo_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const preview = bool.fromEnvironment('DEMO_MODE', defaultValue: true);
  if (preview) {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'sb_publishable_local_preview',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    runApp(DemoApp(store: DemoStore(client, 'patient', localPreview: true)));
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
    await Supabase.initialize(
      url: url,
      publishableKey: key,
      // Shared demonstration devices must not retain refresh tokens on disk.
      authOptions: const FlutterAuthClientOptions(persistSession: false),
    );
    if (const bool.fromEnvironment('CLOUD_DEMO')) {
      await Supabase.instance.client.auth.signInAnonymously(
        data: {'demo_channel': channel},
      );
    }
    runApp(DemoApp(store: DemoStore(Supabase.instance.client, channel)));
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
