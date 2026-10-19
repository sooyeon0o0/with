import 'package:flutter/material.dart';
import '../../services/demo_store.dart';

class ConnectionNotice extends StatelessWidget {
  const ConnectionNotice({super.key, required this.store});
  final DemoStore store;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(store.error ?? '조회 가능한 일정이 없습니다.'),
            if (store.pendingDeviceId != null) ...[
              const SizedBox(height: 16),
              const Text('연결 코드를 담당자에게 전달해 주세요.'),
              const SizedBox(height: 8),
              SelectableText(store.pendingDeviceId!),
              const SizedBox(height: 16),
              const Text('이 창을 열어 둔 채 승인을 기다려 주세요.\n새로고침하면 연결 코드가 바뀝니다.'),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: store.reconnect,
              child: const Text('다시 확인'),
            ),
          ],
        ),
      ),
    ),
  );
}
