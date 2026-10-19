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
              const Text(
                '처음 한 번 연결하면 다음부터 자동으로 연결됩니다.\n로그아웃하거나 앱·사이트 데이터를 삭제하면 다시 연결해야 합니다.',
              ),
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
