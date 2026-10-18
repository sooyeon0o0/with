import 'package:flutter/material.dart';
import '../services/demo_store.dart';
import '../ui/pages/figma_workspace.dart';

class DemoApp extends StatefulWidget {
  const DemoApp({super.key, required this.store});
  final DemoStore store;
  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.store.reconnect();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: widget.store.channel == 'staff' ? '곁 · 의료진' : '곁 · 환자',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'NotoSansKR',
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff00749e)),
      scaffoldBackgroundColor: Colors.white,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      useMaterial3: true,
    ),
    home: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => widget.store.signedIn
          ? FigmaWorkspace(store: widget.store)
          : LoginPage(store: widget.store),
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.store});
  final DemoStore store;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    await widget.store.login(_email.text, _password.text);
    if (mounted) _password.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 400,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('곁', style: Theme.of(context).textTheme.displayMedium),
                const SizedBox(height: 12),
                Text(
                  widget.store.channel == 'staff' ? '의료진 업무 공간' : '나의 수술·입원 여정',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('교수님·팀원 시연용 · 모든 환자는 가상 인물입니다.'),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: '이메일'),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [],
                  validator: (v) =>
                      v != null && v.contains('@') ? null : '이메일을 입력해 주세요.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: '비밀번호'),
                  onFieldSubmitted: (_) {
                    if (!widget.store.busy) _login();
                  },
                  validator: (v) =>
                      v == null || v.isEmpty ? '비밀번호를 입력해 주세요.' : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: widget.store.busy ? null : _login,
                  child: Text(widget.store.busy ? '로그인 중…' : '로그인'),
                ),
                if (widget.store.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      widget.store.error!,
                      semanticsLabel: widget.store.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
