import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../app/figma_assets.dart';
import '../../core/models/care_case.dart';
import '../../core/models/patient_update.dart';
import '../../services/demo_store.dart';
import '../common/connection_notice.dart';
import 'dashboard.dart';
import 'figma_patient.dart';

class FigmaWorkspace extends StatefulWidget {
  const FigmaWorkspace({super.key, required this.store});
  final DemoStore store;
  @override
  State<FigmaWorkspace> createState() => _FigmaWorkspaceState();
}

class _FigmaWorkspaceState extends State<FigmaWorkspace> {
  String patientPage = 'patient', webPage = 'rooms';
  bool showPatientPreview = true;
  String? selectedCaseId;
  DemoStore get store => widget.store;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        if (store.localPreview)
          Container(
            color: const Color(0xffe6f7ff),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '10/18 UI · 로컬 가상 시연',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                for (final e in {'patient': '환자 화면', 'staff': '의료진 화면'}.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: store.role == e.key,
                    onSelected: store.busy
                        ? null
                        : (_) => store.enterPreview(e.key),
                  ),
              ],
            ),
          ),
        Expanded(
          child: store.channel == 'patient'
              ? Center(
                  child: SizedBox(
                    width: 412,
                    child: PatientFrame(
                      store: store,
                      caseId: selectedCaseId,
                      screen: patientPage,
                      navigate: (s) => setState(() => patientPage = s),
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final split =
                        showPatientPreview && constraints.maxWidth >= 1500;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: _web(context)),
                        if (split)
                          SizedBox(
                            width: 436,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 24),
                              child: PatientFrame(
                                store: store,
                                caseId: selectedCaseId,
                                screen: patientPage,
                                navigate: (s) =>
                                    setState(() => patientPage = s),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
      ],
    ),
  );

  Future<void> _restartDemo(CareCase c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('시연을 처음부터 시작할까요?'),
        content: const Text(
          '가상환자 A를 수술 준비 단계로 돌리고 일정·안내를 새 시연 기준으로 설정합니다. '
          '기존 알림과 안내 확인 기록은 지워집니다.\n\n'
          '기기 연결과 의료진 권한은 유지됩니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('처음부터 시작'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final success = await store.restartDemo(c);
    if (!mounted) return;
    if (success) {
      setState(() {
        patientPage = 'patient';
        webPage = 'rooms';
        selectedCaseId = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('시연을 처음부터 시작했습니다.')));
    }
  }

  Widget _web(BuildContext context) {
    if (store.loading) return const Center(child: CircularProgressIndicator());
    if (store.error != null && store.cases.isEmpty) {
      return ConnectionNotice(store: store);
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: box.maxWidth < 1100 ? 1100 : box.maxWidth,
          child: Column(
            children: [
              Container(
                height: 72,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xffdddddd)),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      figmaAssets['webDetail_img']!,
                      width: 28,
                      height: 28,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '곁',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('의료진 웹'),
                    const Spacer(),
                    SvgPicture.asset(
                      figmaAssets['webDetail_imgEllipse']!,
                      width: 8,
                      height: 8,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      store.localPreview
                          ? '가상 시연'
                          : store.connected
                          ? '연결됨'
                          : '연결 확인 필요',
                    ),
                    const SizedBox(width: 24),
                    Text(
                      store.localPreview
                          ? '가상의료진 · 시연'
                          : '${store.name ?? ''} · 의료진',
                    ),
                    const SizedBox(width: 24),
                    TextButton(
                      onPressed: store.refresh,
                      child: const Text('새로고침'),
                    ),
                    if (!store.localPreview)
                      TextButton(
                        onPressed: store.logout,
                        child: const Text('로그아웃'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 224,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          right: BorderSide(color: Color(0xffdddddd)),
                        ),
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('업무 메뉴'),
                          const SizedBox(height: 16),
                          for (final e in {
                            'rooms': '수술실 현황',
                            'list': '수술 환자 목록',
                          }.entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  alignment: Alignment.centerLeft,
                                  foregroundColor: Colors.black,
                                  backgroundColor: webPage == e.key
                                      ? const Color(0xfff3f3f3)
                                      : Colors.white,
                                  shape: const RoundedRectangleBorder(),
                                ),
                                onPressed: () =>
                                    setState(() => webPage = e.key),
                                child: Text(e.value),
                              ),
                            ),
                          const Divider(),
                          const Text(
                            '담당 환자와 허용된 정보만 표시됩니다.',
                            style: TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () => _patientPreview(context),
                            child: const Text('환자 앱 미리보기'),
                          ),
                          for (final c in store.cases.where(
                            store.canRestartDemo,
                          ))
                            TextButton(
                              onPressed: store.busy
                                  ? null
                                  : () => _restartDemo(c),
                              child: const Text('시연 처음부터 시작'),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              webPage == 'rooms'
                                  ? '수술실 현황'
                                  : webPage == 'list'
                                  ? '수술 환자 목록'
                                  : '환자 상세',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (store.error != null)
                              Text(
                                store.error!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            if (webPage == 'rooms')
                              _rooms()
                            else if (webPage == 'list')
                              _list()
                            else
                              _detail(context),
                            if (store.cases.isEmpty)
                              const Text('조회 가능한 담당 환자가 없습니다.'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _patientPreview(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      child: SizedBox(
        width: 412,
        height: 892,
        child: StatefulBuilder(
          builder: (context, update) => ListenableBuilder(
            listenable: store,
            builder: (context, _) => PatientFrame(
              store: store,
              caseId: selectedCaseId,
              screen: patientPage,
              navigate: (s) => update(() => patientPage = s),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _rooms() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          for (final entry in {
            '오늘 예정': store.cases.length,
            '수술 중': store.cases
                .where((c) => c.stage == CareStage.surgery)
                .length,
            '수술 대기': store.cases
                .where((c) => c.stage.index < CareStage.surgery.index)
                .length,
            '수술 종료': store.cases
                .where((c) => c.stage.index > CareStage.surgery.index)
                .length,
          }.entries)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xffdddddd)),
                ),
                child: Column(
                  children: [
                    Text(entry.key),
                    Text(
                      '${entry.value}건',
                      style: const TextStyle(
                        color: figmaBlue,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text('현재 담당 환자 기준', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('상태 범례'),
          for (final entry in {
            '수술 중': const Color(0xffe5f1e9),
            '수술 대기': const Color(0xfffff3d8),
            '수술 종료': figmaWarning,
          }.entries)
            Container(
              color: entry.value,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Text(entry.key),
            ),
          const Text('● 소독중', style: TextStyle(color: Color(0xffab3d35))),
        ],
      ),
      for (var area = 0; area < 3; area++) ...[
        const SizedBox(height: 20),
        Text(
          '${['A', 'B', 'C'][area]}구역',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 1; i <= 4; i++) Expanded(child: _room(area * 4 + i)),
          ],
        ),
      ],
    ],
  );
  Widget _room(int number) {
    final closed = {3, 7, 11}.contains(number);
    final patients = number == 4 ? store.cases : <CareCase>[];
    return Container(
      height: 154,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffdddddd)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$number번 수술방'),
          const SizedBox(height: 10),
          if (closed)
            const Expanded(
              child: ColoredBox(
                color: Color(0xffe6f2fa),
                child: Center(child: Text('미개설')),
              ),
            )
          else if (patients.isEmpty)
            const Expanded(child: Center(child: Text('오늘 일정 없음')))
          else
            for (final c in patients)
              InkWell(
                onTap: () => setState(() {
                  selectedCaseId = c.id;
                  webPage = 'detail';
                }),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  color: c.stage.index > CareStage.surgery.index
                      ? figmaWarning
                      : c.stage == CareStage.surgery
                      ? const Color(0xffe5f1e9)
                      : const Color(0xfffff3d8),
                  child: Text(
                    '${c.name} · ${stageMessage(c.stage)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _list() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('오늘 수술 · 담당 환자'),
      const SizedBox(height: 24),
      DataTable(
        showCheckboxColumn: false,
        headingRowColor: const WidgetStatePropertyAll(Color(0xfff3f3f3)),
        columns: [
          for (final s in ['환자', '수술 상태', '수술명·일자', '수술방·예상', '방문·면담'])
            DataColumn(label: Text(s)),
        ],
        rows: [
          for (final c in store.cases)
            DataRow(
              onSelectChanged: (_) => setState(() => webPage = 'detail'),
              cells: [
                DataCell(Text(c.name)),
                DataCell(Text(stageMessage(c.stage))),
                const DataCell(Text('가상 수술 A')),
                DataCell(
                  Text('4번 수술방\n${timeRange(c.expectedMin, c.expectedMax)}'),
                ),
                DataCell(Text(timeRange(c.roundsMin, c.roundsMax))),
              ],
            ),
        ],
      ),
      const SizedBox(height: 16),
      const Text('행을 선택하면 환자 상세 패널이 열립니다.'),
    ],
  );
  Widget _detail(BuildContext context) {
    if (store.cases.isEmpty) return const SizedBox();
    final c = store.cases.firstWhere(
      (c) => c.id == selectedCaseId,
      orElse: () => store.cases.first,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 250,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xffdddddd)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('선택한 환자'),
              const SizedBox(height: 16),
              Text(
                c.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text('P-001 · 가상 환자'),
              const SizedBox(height: 16),
              Text(stageMessage(c.stage)),
              const SizedBox(height: 16),
              const Text(
                '담당 관계와 역할에 따라 변경 동작이 다르게 표시됩니다.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xffdddddd)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${c.name} · P-001',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text('가상 수술 A · 4번 수술방'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (store.canAdvance(c.stage))
                      FilledButton(
                        onPressed: store.busy
                            ? null
                            : () => _advance(context, c),
                        child: Text('${c.stage.next!.label} 단계로 변경'),
                      ),
                    OutlinedButton(
                      onPressed: store.busy
                          ? null
                          : () => _edit(context, c, 'guidance'),
                      child: const Text('금식·복약·회진·면담 안내'),
                    ),
                    if (store.editingRole == 'doctor') ...[
                      OutlinedButton(
                        onPressed: store.busy
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                builder: (_) =>
                                    EditCareDialog(store: store, careCase: c),
                              ),
                        child: const Text('예상시간 수정·지연 안내'),
                      ),
                      OutlinedButton(
                        onPressed: store.busy
                            ? null
                            : () => _edit(context, c, 'schedule'),
                        child: const Text('수술·회진 일정 변경'),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                const Text('진행·일정     수술·입원     지연·공개     처방·수액'),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final stage in CareStage.values)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.stage == stage
                              ? const Color(0xfff4ab9f)
                              : const Color(0xfff3f3f3),
                          border: Border.all(color: const Color(0xffdddddd)),
                        ),
                        child: Text(
                          '${stage.index < c.stage.index
                              ? '완료'
                              : c.stage == stage
                              ? '현재'
                              : '예정'}\n${stage.label}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('최신 입실 예상   ${timeRange(c.expectedMin, c.expectedMax)}'),
                const SizedBox(height: 16),
                Text('수술 종료 예상   ${timeRange(c.surgeryMin, c.surgeryMax)}'),
                const SizedBox(height: 16),
                Text('담당의 회진   ${timeRange(c.roundsMin, c.roundsMax)}'),
                const SizedBox(height: 16),
                Text('면담 일정   ${c.meeting}'),
                const SizedBox(height: 20),
                for (final entry in guidanceLabels.entries)
                  Text('${entry.value}   ${c.guidance[entry.key] ?? '확인 중'}'),
                if (store.notes[c.id] != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('의료진 내부 메모: ${store.notes[c.id]}'),
                  ),
                const SizedBox(height: 24),
                Container(
                  color: figmaWarning,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '앱 공개 미리보기',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text('환자 앱 · ${stageMessage(c.stage)}'),
                      Text(c.message),
                      Text(
                        '${store.acknowledgements[c.id] == c.version ? '환자 안내 확인 완료' : '환자 안내 미확인'} · ${clockTime(c.updatedAt)} 갱신',
                      ),
                      TextButton(
                        onPressed: () => _patientPreview(context),
                        child: const Text('환자 앱 열기'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _advance(BuildContext context, CareCase c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('단계 변경'),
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
    if (ok == true) {
      await store.save(() => store.repository.update(c, stage: c.stage.next));
    }
  }

  Future<void> _edit(BuildContext context, CareCase c, String kind) =>
      showDialog<void>(
        context: context,
        builder: (_) => PatientUpdateDialog(store: store, c: c, kind: kind),
      );
}

class PatientUpdateDialog extends StatefulWidget {
  const PatientUpdateDialog({
    super.key,
    required this.store,
    required this.c,
    required this.kind,
  });
  final DemoStore store;
  final CareCase c;
  final String kind;
  @override
  State<PatientUpdateDialog> createState() => _PatientUpdateDialogState();
}

class _PatientUpdateDialogState extends State<PatientUpdateDialog> {
  late final fields = <String, TextEditingController>{
    if (widget.kind == 'guidance')
      for (final e in guidanceLabels.entries)
        e.key: TextEditingController(text: widget.c.guidance[e.key] ?? '')
    else ...{
      for (final e in {
        'surgery_min': widget.c.surgeryMin ?? widget.c.expectedMin,
        'surgery_max': widget.c.surgeryMax ?? widget.c.expectedMax,
        'rounds_min':
            widget.c.roundsMin ??
            widget.c.expectedMin.add(const Duration(hours: 2)),
        'rounds_max':
            widget.c.roundsMax ??
            widget.c.expectedMax.add(const Duration(hours: 2)),
      }.entries)
        e.key: TextEditingController(text: _local(e.value)),
      'meeting': TextEditingController(text: widget.c.meeting),
    },
  };
  bool saving = false;
  String? error;
  String _local(DateTime t) => t
      .toUtc()
      .add(const Duration(hours: 9))
      .toIso8601String()
      .substring(0, 16);
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final payload = <String, dynamic>{
        for (final e in fields.entries) e.key: e.value.text.trim(),
      };
      if (widget.kind == 'schedule') {
        for (final k in [
          'surgery_min',
          'surgery_max',
          'rounds_min',
          'rounds_max',
        ]) {
          payload[k] = DateTime.parse(
            '${payload[k]}+09:00',
          ).toUtc().toIso8601String();
        }
      }
      validatePatientUpdate(widget.store.editingRole, widget.kind, payload);
      await widget.store.repository.publish(widget.c, widget.kind, payload);
      await widget.store.refresh();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = '저장 실패. 시간 범위·권한·최신 변경을 확인해 주세요. 입력은 유지됩니다.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      title: Text(widget.kind == 'guidance' ? '환자 공개 안내 갱신' : '수술·회진 일정 변경'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('가상 시연용 확인된 안내만 입력합니다. 저장하면 환자 화면과 알림에 반영됩니다.'),
              const SizedBox(height: 16),
              for (final e in fields.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TextField(
                    controller: e.value,
                    enabled: !saving,
                    maxLength: e.key.endsWith('_min') || e.key.endsWith('_max')
                        ? null
                        : 500,
                    decoration: InputDecoration(
                      labelText:
                          guidanceLabels[e.key] ??
                          {
                            'surgery_min': '수술 종료 예상 시작 (한국 시간)',
                            'surgery_max': '수술 종료 예상 끝 (한국 시간)',
                            'rounds_min': '회진 예상 시작 (한국 시간)',
                            'rounds_max': '회진 예상 끝 (한국 시간)',
                            'meeting': '면담 안내',
                          }[e.key],
                      hintText: '2026-10-18T18:10',
                    ),
                  ),
                ),
              if (error != null) Text(error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: Text(saving ? '저장 중…' : '저장하고 환자에게 반영'),
        ),
      ],
    ),
  );
}
