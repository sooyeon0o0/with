import 'package:flutter/material.dart';
import '../../core/models/care_case.dart';
import '../../services/demo_store.dart';
import '../common/staff_modal.dart';
import 'figma_patient.dart' show timeRange;

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.store});
  final DemoStore store;

  Future<void> _advance(BuildContext context, CareCase c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('진행 단계 변경'),
        content: Text('${c.name}\n${c.stage.label} → ${c.stage.next!.label}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('변경'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await store.save(() => store.repository.update(c, stage: c.stage.next));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(store.channel == 'staff' ? '곁 · 담당 환자' : '곁 · 오늘의 여정'),
      actions: [
        if (!store.localPreview)
          TextButton(
            onPressed: store.busy ? null : store.logout,
            child: const Text('로그아웃'),
          ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (store.localPreview && store.previewRoleSwitch) ...[
                    const Text('로컬 가상 시연 · 로그인 없이 이용 · 새로고침하면 초기화됩니다.'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in {
                          'patient': '환자 화면',
                          'staff': '의료진 화면',
                        }.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: store.role == entry.key,
                            onSelected: store.busy
                                ? null
                                : (_) => store.enterPreview(entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        store.name ?? '계정 확인 중',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Chip(label: Text('가상 환자 시연')),
                      Text(
                        store.localPreview
                            ? '가상 데이터로 체험 중'
                            : store.connected
                            ? '실시간 연결됨'
                            : '실시간 연결 확인 필요',
                      ),
                      TextButton(
                        onPressed: store.loading ? null : store.reconnect,
                        child: Text(store.localPreview ? '새로 불러오기' : '다시 연결'),
                      ),
                    ],
                  ),
                  const Text('시간은 한국 시간(KST)이며 예상 범위는 확정 시간이 아닙니다.'),
                  if (store.error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        store.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (store.loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (store.error == null && store.cases.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('조회 가능한 일정이 없습니다. 담당 배정을 확인해 주세요.'),
                    ),
                  for (final c in store.cases) _caseCard(context, c),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _caseCard(BuildContext context, CareCase c) {
    final acknowledged = store.acknowledgements[c.id] == c.version;
    final isPatient = store.channel == 'patient';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final stage in CareStage.flow)
                  Chip(
                    label: Text(
                      '${stage.index < c.stage.index ? '✓ ' : ''}${stage.label}',
                    ),
                    backgroundColor: stage == c.stage
                        ? const Color(0xffbde4ce)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '예상 입실  ${seoulTime(c.expectedMin)} ~ ${seoulTime(c.expectedMax)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(c.message),
            const SizedBox(height: 12),
            Text(
              '마지막 확인 ${seoulTime(c.updatedAt)} · ${acknowledged ? '환자 안내 확인 완료' : '환자 안내 미확인'}',
            ),
            if (isPatient)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: FilledButton(
                  onPressed: store.busy || acknowledged
                      ? null
                      : () => store.save(() => store.repository.acknowledge(c)),
                  child: Text(acknowledged ? '확인한 안내입니다' : '안내를 확인했어요'),
                ),
              ),
            if (!isPatient) ...[
              if (store.notes[c.id] != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('의료진 전용 메모: ${store.notes[c.id]}'),
                ),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (store.canAdvance(c.stage, caseId: c.id))
                    FilledButton(
                      onPressed: store.busy ? null : () => _advance(context, c),
                      child: Text('${c.stage.next!.label} 단계로 변경'),
                    ),
                  if (store.editingRole == 'doctor')
                    OutlinedButton(
                      onPressed: store.busy
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              builder: (_) =>
                                  EditCareDialog(store: store, careCase: c),
                            ),
                      child: const Text('예상시간·환자 안내 수정'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EditCareDialog extends StatefulWidget {
  const EditCareDialog({
    super.key,
    required this.store,
    required this.careCase,
  });
  final DemoStore store;
  final CareCase careCase;
  @override
  State<EditCareDialog> createState() => _EditCareDialogState();
}

class _EditCareDialogState extends State<EditCareDialog> {
  late final TextEditingController _message = TextEditingController(
    text: widget.careCase.message,
  );
  int _shift = 0;
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.store.repository.update(
        widget.careCase,
        shiftMinutes: _shift,
        message: _message.text.trim(),
      );
      await widget.store.refresh();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '저장 실패. 다른 변경이 있다면 취소 후 최신 안내를 열어 주세요. 입력 내용은 유지됩니다.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.careCase;
    final shift = Duration(minutes: _shift);
    return StaffModal(
      title: '예상시간 수정·지연 안내',
      subtitle: staffSubtitle(c),
      busy: _saving,
      primaryLabel: _saving ? '저장 중…' : '승인하고 저장',
      onPrimary: _save,
      children: [
        StaffStatRow(
          StaffStat('현재 입실 예상', timeRange(c.expectedMin, c.expectedMax)),
          StaffStat(
            '저장 후 입실 예상',
            timeRange(c.expectedMin.add(shift), c.expectedMax.add(shift)),
            highlight: _shift != 0,
          ),
        ),
        const StaffLabel('입실 예상 범위 이동 · 시연용 10분 간격'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in [-20, -10, 0, 10, 20, 30])
              StaffChip(
                key: ValueKey('shift-$n'),
                label: n == 0
                    ? '변경 없음'
                    : n > 0
                    ? '+$n분'
                    : '−${-n}분',
                selected: _shift == n,
                onTap: _saving ? null : () => setState(() => _shift = n),
              ),
          ],
        ),
        StaffField(
          label: '환자에게 보이는 안내',
          child: TextFormField(
            controller: _message,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            enabled: !_saving,
          ),
        ),
        const StaffNotice('진단·다른 환자 정보 등 내부 상세 사유는 입력하지 마세요.', warning: true),
        const StaffNotice('의사 승인으로 저장되며 환자 앱과 알림에 바로 반영됩니다.'),
        if (_error != null) StaffNotice(_error!, warning: true),
      ],
    );
  }
}
