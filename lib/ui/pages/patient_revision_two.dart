import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/models/care_case.dart';
import '../../services/demo_store.dart';
import 'figma_patient.dart'
    show clockTime, guidanceText, patientDate, stageMessage, timeRange;

const _blue = Color(0xff0066cc);
const _cardBlue = Color(0xff2d98f0);
const _muted = Color(0xff6e6e73);
const _background = Color(0xfff5f5f7);
const _warning = Color(0xfffff4e8);

/// The revised frames only. Recovery/ward routes retain the original UI.
class PatientRevisionTwo extends StatefulWidget {
  const PatientRevisionTwo({
    super.key,
    required this.store,
    required this.careCase,
    required this.screen,
    required this.navigate,
    this.now,
  });
  static const screens = {
    'patient',
    'surgery',
    'guidance',
    'guidanceDetails',
    'patientAlerts',
    'patientDelay',
    'patientAfterSchedule',
    'sharing',
    'usabilityFeedback',
  };
  final DemoStore store;
  final CareCase careCase;
  final String screen;
  final ValueChanged<String> navigate;
  final DateTime? now;
  @override
  State<PatientRevisionTwo> createState() => _PatientRevisionTwoState();
}

class _PatientRevisionTwoState extends State<PatientRevisionTwo> {
  bool large = true, sharing = false, chat = false, refreshing = false;
  int? draft;
  final List<int> messages = [];
  final chatScroll = ScrollController();
  CareCase get c => widget.careCase;
  String get page => widget.screen;
  String range(DateTime? min, DateTime? max) =>
      timeRange(min, max, now: widget.now);
  String get updated => '${clockTime(c.updatedAt)} 갱신';
  String alertTarget(Object? screen) => screen == 'guidance'
      ? 'guidanceDetails'
      : {...PatientRevisionTwo.screens, 'recovery', 'ward'}.contains(screen)
      ? screen as String
      : 'surgery';
  static const questions = [
    '수술 예상시간을 알려주세요',
    '회진 일정이 왜 바뀌었나요?',
    '면담 일정은 언제인가요?',
  ];
  @override
  void dispose() {
    chatScroll.dispose();
    super.dispose();
  }

  Widget text(
    String value,
    double size, {
    Color color = const Color(0xff1d1d1f),
    FontWeight weight = FontWeight.w500,
    TextAlign? align,
  }) => Text(
    value,
    textAlign: align,
    style: TextStyle(
      fontSize: size + (large ? 2 : 0),
      height: 1.3,
      color: color,
      fontWeight: weight,
    ),
  );
  Widget svg(String file, [double size = 24]) => SvgPicture.asset(
    'assets/figma/revision_two/$file.svg',
    width: size,
    height: size,
  );

  Widget fontControl() => Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xffd6dbe3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final bigger in [false, true])
          Semantics(
            selected: large == bigger,
            child: SizedBox(
              width: 46,
              height: 44,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: large == bigger
                      ? const Color(0xffe8f2ff)
                      : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => setState(() => large = bigger),
                child: Text(
                  '가',
                  semanticsLabel: bigger ? '글씨 크게' : '글씨 기본',
                  style: TextStyle(
                    fontSize: bigger ? 24 : 18,
                    fontWeight: FontWeight.bold,
                    color: large == bigger ? _blue : _muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget panel(
    String title,
    String value, {
    String? detail,
    Color color = Colors.white,
    VoidCallback? onTap,
    double gap = 16,
  }) {
    final white = color == _cardBlue;
    final foreground = white
        ? Colors.white
        : color == _warning
        ? const Color(0xff794632)
        : const Color(0xff1d1d1f);
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: color == Colors.white || color == const Color(0xffe8f2ff)
              ? const BorderSide(color: Color(0xffe0e0e0))
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text(
                  title,
                  16,
                  color: white
                      ? Colors.white
                      : color == _warning
                      ? foreground
                      : _muted,
                ),
                const SizedBox(height: 8),
                text(
                  value,
                  22,
                  color: onTap != null && value.contains('›')
                      ? _blue
                      : foreground,
                  weight: FontWeight.w700,
                ),
                if (detail != null) ...[
                  const SizedBox(height: 8),
                  text(
                    detail,
                    16,
                    color: onTap != null && detail.contains('›')
                        ? _blue
                        : white || color == _warning
                        ? foreground
                        : _muted,
                    align: detail.contains('›') ? TextAlign.center : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget action(String label, VoidCallback callback) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _cardBlue,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onPressed: callback,
      child: text(label, 18, color: Colors.white),
    ),
  );

  String get title => switch (page) {
    'patient' => '${c.name}님, 안녕하세요',
    'surgery' => '나의 여정',
    'patientAlerts' => '알림',
    'patientDelay' => '입실 예상시간 안내',
    'patientAfterSchedule' => '수술·회진 일정 안내',
    'sharing' => '보호자 공유',
    'guidanceDetails' => '오늘의 안내',
    _ =>
      c.stage == CareStage.recovery
          ? '회복실 단계 안내'
          : c.stage == CareStage.discharged
          ? '퇴원 안내'
          : c.stage == CareStage.inpatient
          ? '입원 중 안내'
          : c.stage.index >= CareStage.ward.index
          ? '병실 단계 안내'
          : '수술 단계 안내',
  };
  String get subtitle => switch (page) {
    'patient' => patientDate(widget.now ?? DateTime.now()),
    'surgery' => '수술 준비부터 병실 회복까지 함께해요',
    'patientAlerts' => '수술 단계와 일정 변경을 확인해요',
    'patientDelay' => '${patientDate(widget.now ?? DateTime.now())} · 입실 전 안내',
    'patientAfterSchedule' =>
      '${patientDate(widget.now ?? DateTime.now())} · $updated',
    'sharing' => '공유 상태를 직접 설정해 보세요',
    'guidanceDetails' => '현재 단계 · ${stageMessage(c.stage)} · 자동 갱신',
    _ =>
      c.stage == CareStage.recovery
          ? '수술 종료 후 회복실에서 관찰 중이에요'
          : c.stage == CareStage.discharged
          ? '퇴원이 확인되었어요'
          : c.stage == CareStage.inpatient
          ? '병실에서 입원 중이에요'
          : c.stage.index >= CareStage.ward.index
          ? '회복실 관찰 후 병실로 이동했어요'
          : '${patientDate(widget.now ?? DateTime.now())} · 단계별 자동 갱신',
  };

  Future<void> refresh() async {
    if (refreshing) return;
    setState(() => refreshing = true);
    try {
      await widget.store.refresh();
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) => page == 'usabilityFeedback'
      ? feedbackPage()
      : ColoredBox(
          color: _background,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        key: ValueKey('scroll-$page'),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                text(
                                  page == 'sharing'
                                      ? '가상 데이터 · 공유 기능 시연'
                                      : '가상 데이터 시연',
                                  16,
                                  color: _muted,
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 60,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (page == 'patientAlerts')
                                        TextButton(
                                          onPressed: () =>
                                              widget.navigate('patient'),
                                          child: const Text(
                                            '←',
                                            semanticsLabel: '오늘 화면으로 돌아가기',
                                            style: TextStyle(
                                              fontSize: 32,
                                              color: _blue,
                                            ),
                                          ),
                                        )
                                      else ...[
                                        svg('d3a45'),
                                        text(
                                          '곁',
                                          30,
                                          color: _blue,
                                          weight: FontWeight.bold,
                                        ),
                                      ],
                                      text('환자', 14, color: _muted),
                                      if (page != 'patientAlerts')
                                        Semantics(
                                          label:
                                              widget.store.hasUnreadAlerts(c.id)
                                              ? '읽지 않은 알림 있음'
                                              : '새 알림 없음',
                                          child: IconButton(
                                            tooltip: '알림',
                                            onPressed: () => widget.navigate(
                                              'patientAlerts',
                                            ),
                                            icon: Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                svg('f9058'),
                                                if (widget.store
                                                    .hasUnreadAlerts(c.id))
                                                  Positioned(
                                                    right: -2,
                                                    top: -2,
                                                    child: Container(
                                                      key: const ValueKey(
                                                        'unread-alert-dot',
                                                      ),
                                                      width: 9,
                                                      height: 9,
                                                      decoration:
                                                          const BoxDecoration(
                                                            color: Colors.red,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                text(
                                  title,
                                  page == 'patient' ? 30 : 32,
                                  weight: FontWeight.w700,
                                ),
                                const SizedBox(height: 4),
                                if (page == 'patient')
                                  Row(
                                    children: [
                                      Expanded(
                                        child: text(
                                          subtitle,
                                          18,
                                          color: _muted,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: refreshing ? null : refresh,
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            svg('4eb7e', 20),
                                            const SizedBox(width: 4),
                                            text(
                                              refreshing ? '확인 중' : '새로고침',
                                              14,
                                              color: _muted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  text(subtitle, 18, color: _muted),
                                if (page == 'patient')
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xffe8e8ec),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: text(
                                      '$updated · 예상 시간은 달라질 수 있어요',
                                      18,
                                      color: _muted,
                                    ),
                                  ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(
                                top: page == 'patient' ? 0 : 24,
                                bottom: 8,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: content(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if ({'patientDelay', 'patientAfterSchedule'}.contains(page))
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _blue,
                              minimumSize: const Size(128, 52),
                            ),
                            onPressed: () => setState(() {
                              chat = true;
                              draft = null;
                              messages.clear();
                            }),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                svg('dfb3f', 22),
                                const SizedBox(width: 8),
                                text(
                                  'AI 안내',
                                  16,
                                  color: Colors.white,
                                  weight: FontWeight.bold,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (page != 'patientAlerts') ...[
                      const SizedBox(height: 4),
                      navigation(),
                    ],
                  ],
                ),
              ),
              Positioned(right: 24, top: 8, child: fontControl()),
              if (chat) Positioned.fill(child: chatPanel()),
            ],
          ),
        );

  List<Widget> content() {
    if (page == 'sharing') {
      return [
        panel(
          '현재 공유 상태',
          sharing ? '공유 중 · 시연' : '공유하지 않음',
          detail: sharing ? '실제 전송 없이 공유 상태를 시연하고 있어요.' : '아직 보호자에게 공유하지 않아요.',
        ),
        panel('공유 범위', '현재 단계와 일정 안내', detail: '이 화면은 실제 전송 없는 시연이에요.'),
        action(
          sharing ? '공유 중지 시연' : '공유 시작 시연',
          () => setState(() => sharing = !sharing),
        ),
        action('공유할 안내 확인하기', () => widget.navigate('guidance')),
      ];
    }
    if (page == 'patientAlerts') {
      final alerts = widget.store.alerts
          .where((a) => a['case_id'] == c.id)
          .toList();
      return [
        if (alerts.isEmpty)
          panel(
            '변경 알림',
            '아직 새로운 알림이 없어요',
            detail: '의료진이 정보를 변경하면 이곳에서 확인할 수 있어요.',
          ),
        for (final a in alerts)
          panel(
            '${widget.store.isAlertUnread(a) ? '새 알림' : '읽음'} · ${switch (a['screen']) {
              'guidance' => '안내 변경',
              'patientDelay' => '입실 지연',
              'patientAfterSchedule' => '일정 변경',
              _ => '단계 변경',
            }} · ${clockTime(DateTime.tryParse(a['created_at'] as String? ?? ''))} 갱신',
            a['title'] as String,
            color: widget.store.isAlertUnread(a)
                ? const Color(0xffe8f2ff)
                : Colors.white,
            onTap: () => widget.navigate(alertTarget(a['screen'])),
          ),
        if (widget.store.channel == 'patient')
          TextButton(
            onPressed:
                widget.store.busy ||
                    widget.store.acknowledgements[c.id] == c.version
                ? null
                : () => widget.store.save(
                    () => widget.store.repository.acknowledge(c),
                  ),
            child: Text(
              widget.store.acknowledgements[c.id] == c.version
                  ? '확인한 안내입니다'
                  : '안내를 확인했어요',
            ),
          ),
      ];
    }
    if (page == 'patientDelay') {
      return [
        panel(
          '입실 예상시간 안내',
          '${range(c.expectedMin, c.expectedMax)} 예상',
          color: _cardBlue,
          detail: '$updated · 확정 시간은 의료진 확인 후 안내합니다.',
        ),
        panel(
          '일정 지연 안내',
          c.message,
          detail: '변경이 생기면 확인된 내용으로 다시 알려드려요.',
          color: _warning,
        ),
        panel(
          '다음 안내',
          '수술 진행 상태 확인',
          detail: '오늘 일정 화면에서 최신 상태를 확인해 주세요.',
          onTap: () => widget.navigate('surgery'),
        ),
        if (widget.store.localPreview)
          TextButton(
            onPressed: () => widget.navigate('usabilityFeedback'),
            child: const Text('사용성 피드백 예시 보기'),
          ),
      ];
    }
    if (page == 'patientAfterSchedule') {
      return [
        panel(
          '수술 일정 안내',
          c.surgeryMin == null
              ? '수술 일정 확인 중'
              : '예상 종료 ${range(c.surgeryMin, c.surgeryMax)}',
          detail: '$updated · 예상시간은 달라질 수 있어요.',
          color: _cardBlue,
          gap: 43,
        ),
        panel(
          '회진 일정 안내',
          guidanceText(c, 'rounds', now: widget.now),
          detail: '확인된 예상 범위이며 변경 시 다시 안내합니다.',
          color: _warning,
          gap: 43,
        ),
        panel('면담 일정 안내', c.meeting, detail: '의료진이 일정을 등록하면 알림으로 안내합니다.'),
      ];
    }
    if (page == 'guidanceDetails') {
      return [
        for (final key in ['fasting', 'medication', 'rounds', 'infusion'])
          panel(
            {
              'fasting': '금식 안내',
              'medication': '복약 안내',
              'rounds': '회진·면담 안내',
              'infusion': '수액 안내',
            }[key]!,
            guidanceText(c, key, now: widget.now),
            detail: switch (key) {
              'fasting' => '금식 시간은 의료진의 확인 후 표시됩니다.',
              'medication' => '투여 완료 여부는 의료진 확인 후 표시됩니다.',
              'rounds' => '면담 · ${c.meeting}',
              _ => '$updated · 달라질 수 있어요.',
            },
            color: key == 'fasting' ? _warning : Colors.white,
            gap: 8,
          ),
        action('오늘 일정 확인하기', () => widget.navigate('patient')),
      ];
    }
    if (page == 'guidance') {
      return [
        panel(
          '현재 단계${c.stage.index < CareStage.recovery.index ? ' 안내' : ''}',
          stageMessage(c.stage),
          detail:
              '${c.stage == CareStage.recovery
                  ? '회복실 도착 확인 · '
                  : c.stage.index >= CareStage.ward.index
                  ? '병실 도착 확인 · '
                  : ''}$updated',
          color: _cardBlue,
          gap: c.stage.index < CareStage.recovery.index ? 43 : 8,
        ),
        if (c.stage.index < CareStage.recovery.index)
          panel(
            '수술 관련 정보',
            '${c.surgeonName ?? '담당의 확인 중'} · ${c.departmentCode ?? '진료과 확인 중'} · ${c.roomLabel}',
            onTap: () => widget.navigate('guidanceDetails'),
          ),
        if (c.stage.index >= CareStage.ward.index)
          action('오늘 안내 보기', () => widget.navigate('guidanceDetails')),
        if (c.stage.index < CareStage.ward.index)
          TextButton(
            onPressed: () => widget.navigate('guidanceDetails'),
            child: text('오늘의 안내 확인하기 ›', 15, color: _blue),
          ),
      ];
    }
    if (page == 'surgery') {
      return [
        text('$updated · 자동 갱신', 14, color: _muted),
        const SizedBox(height: 12),
        journey(),
      ];
    }
    final changes = widget.store.alerts.where(
      (a) =>
          a['case_id'] == c.id &&
          {
            'patientDelay',
            'patientAfterSchedule',
            'guidance',
          }.contains(a['screen']),
    );
    final change = changes.isEmpty ? null : changes.first;
    final beforeEntry = c.stage.index < CareStage.entered.index;
    final next = c.stage.next;
    return [
      panel(
        '현재 여정 · ${c.stage == CareStage.surgery ? '수술' : c.stage.label} 단계',
        stageMessage(c.stage),
        color: _cardBlue,
        onTap: () => widget.navigate('surgery'),
        gap: 19,
      ),
      if (change != null)
        panel(
          '변경된 내용 · 일정',
          change['screen'] == 'patientDelay'
              ? '입실 예상 ${range(c.expectedMin, c.expectedMax)}'
              : '변경된 일정이 있어요',
          detail: '변경 내용은 안내에서 확인 ›',
          onTap: () => widget.navigate(alertTarget(change['screen'])),
          gap: 19,
        ),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              text('지금과 다음 단계', 24, weight: FontWeight.bold),
              const SizedBox(height: 20),
              summaryRow(
                '현재',
                stageMessage(c.stage),
                c.stage == CareStage.discharged ? '완료' : '진행 중',
              ),
              if (next != null)
                summaryRow(
                  '다음',
                  c.stage == CareStage.surgery ? '수술 종료' : next.label,
                  '예정',
                ),
              TextButton(
                onPressed: () => widget.navigate('guidance'),
                child: text('세부 일정은 안내에서 확인 ›', 15, color: _blue),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 19),
      panel(
        '시간 · 약 이름 등 자세한 정보',
        '안내 탭에서 확인하기 ›',
        onTap: () => widget.navigate('guidanceDetails'),
      ),
      if (beforeEntry)
        panel(
          '입실 예상시간',
          range(c.expectedMin, c.expectedMax),
          onTap: () => widget.navigate('patientDelay'),
        ),
    ];
  }

  Widget summaryRow(String label, String value, String status) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        SizedBox(width: 56, child: text(label, 13)),
        Expanded(child: text(value, 18)),
        const SizedBox(width: 8),
        text(
          status,
          16,
          color: status == '진행 중' ? const Color(0xffb54708) : _muted,
        ),
      ],
    ),
  );

  Widget journey() {
    final stages = [
      CareStage.preparing,
      CareStage.waiting,
      CareStage.entered,
      CareStage.anesthesia,
      CareStage.surgery,
      CareStage.recovery,
      CareStage.ward,
      CareStage.inpatient,
      CareStage.discharged,
    ];
    final names = [
      '수술 전 준비',
      '수술 전 대기',
      '수술실 입실',
      '마취 준비',
      '수술 진행',
      '회복실 관찰',
      '병실 복귀',
      '입원 중',
      '퇴원',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (var i = 0; i < names.length; i++)
            Builder(
              builder: (context) {
                final stage = i < stages.length ? stages[i] : null;
                final active =
                    (stage == c.stage && c.stage != CareStage.discharged) ||
                    (i == 0 && c.stage == CareStage.moving);
                final complete =
                    stage != null &&
                    (stage.index < c.stage.index ||
                        (stage == CareStage.discharged &&
                            c.stage == CareStage.discharged)) &&
                    !active;
                final color = active
                    ? const Color(0xffb54708)
                    : complete
                    ? const Color(0xff3f4040)
                    : _muted;
                final dot = active
                    ? '547e0'
                    : complete
                    ? '7ac4e'
                    : '09f87';
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 32,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (i > 0)
                              Positioned(
                                top: 0,
                                bottom: 28,
                                left: 15,
                                child: Container(
                                  width: 2,
                                  color: const Color(0xffc9d8d3),
                                ),
                              ),
                            if (i < names.length - 1)
                              Positioned(
                                top: 28,
                                bottom: 0,
                                left: 15,
                                child: Container(
                                  width: 2,
                                  color: const Color(0xffc9d8d3),
                                ),
                              ),
                            svg(dot, 13),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: text(
                            names[i],
                            20,
                            color: color,
                            weight: active ? FontWeight.bold : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: text(
                          active
                              ? '진행 중'
                              : complete
                              ? '완료'
                              : '예정',
                          18,
                          color: color,
                          weight: active ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget navigation() {
    final selected = page == 'sharing'
        ? 3
        : {'guidance', 'guidanceDetails'}.contains(page)
        ? 2
        : page == 'surgery'
        ? 1
        : 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Material(
                color: i == selected ? const Color(0xffe8f2ff) : Colors.white,
                child: InkWell(
                  onTap: () => widget.navigate(
                    ['patient', 'surgery', 'guidance', 'sharing'][i],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        svg(
                          [
                            i == selected ? '423b2' : '65296',
                            i == selected ? '394a7' : 'df33c',
                            i == selected ? '86582' : '91dc1',
                            '727da',
                          ][i],
                        ),
                        const SizedBox(height: 4),
                        text(
                          ['오늘', '나의 여정', '안내', '보호자 공유'][i],
                          14,
                          color: i == selected ? _blue : _muted,
                          align: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String answer(int question) => switch (question) {
    0 =>
      c.surgeryMin == null
          ? '수술 예상시간을 확인 중이에요. 확인된 내용은 안내 탭에서 알려드려요.'
          : '수술 예상 종료는 ${range(c.surgeryMin, c.surgeryMax)}예요. 예상시간은 달라질 수 있어요.',
    1 =>
      '확인된 회진 안내는 ${guidanceText(c, 'rounds', now: widget.now)}예요. 변경 사유는 의료진에게 확인해 주세요.',
    _ => '면담 일정은 ${c.meeting}이에요. 변경되면 안내에서 확인할 수 있어요.',
  };

  Widget chatPanel() => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          onTap: () => setState(() => chat = false),
          child: Container(color: const Color(0x3d000d1a)),
        ),
      ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 12,
        top: MediaQuery.sizeOf(context).height < 700 ? 60 : 152,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xffe8f2ff),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: svg('a9620', 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          text('곁 AI 안내', 22, weight: FontWeight.bold),
                          text('정해진 답변으로 안내해요', 12, color: _muted),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '대화창 닫기',
                      onPressed: () => setState(() => chat = false),
                      icon: svg('2b6cc', 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(alignment: Alignment.centerRight, child: fontControl()),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    controller: chatScroll,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        bubble('안녕하세요. 곁 AI 안내예요.\n궁금한 항목을 아래에서 선택해 주세요.'),
                        for (final question in messages) ...[
                          bubble(questions[question], mine: true),
                          bubble(answer(question)),
                        ],
                      ],
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.32,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        text('질문을 고른 뒤 전송해 주세요', 14, color: _muted),
                        for (var i = 0; i < questions.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                side: const BorderSide(
                                  color: Color(0xffc7dbf5),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => setState(() => draft = i),
                              child: text(questions[i], 14, color: _blue),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xffd1d6de),
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: text(
                                  draft == null
                                      ? '메시지를 입력해 주세요'
                                      : questions[draft!],
                                  14,
                                  color: _muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: draft == null
                                  ? null
                                  : () {
                                      setState(() {
                                        messages.add(draft!);
                                        draft = null;
                                      });
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (mounted &&
                                                chatScroll.hasClients) {
                                              chatScroll.jumpTo(
                                                chatScroll
                                                    .position
                                                    .maxScrollExtent,
                                              );
                                            }
                                          });
                                    },
                              child: const Text('전송'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        text(
                          '추천 질문 입력·전송을 시연합니다.\n진료·치료 판단은 의료진에게 문의해 주세요.',
                          12,
                          color: _muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
  Widget feedbackSurface(String file, double minHeight, Widget child) =>
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Stack(
          children: [
            Positioned.fill(
              child: SvgPicture.asset(
                'assets/figma/revision_two/$file.svg',
                fit: BoxFit.fill,
              ),
            ),
            child,
          ],
        ),
      );

  Widget feedbackPage() {
    Widget feedbackText(
      String value,
      double size, {
      Color color = const Color(0xff182437),
      bool bold = false,
    }) => Text(
      value,
      style: TextStyle(
        fontSize: size,
        height: 1.4,
        color: color,
        fontWeight: bold ? FontWeight.bold : FontWeight.w400,
      ),
    );
    Widget card(
      String file,
      double height,
      String title,
      String body, {
      Color color = const Color(0xff182437),
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: feedbackSurface(
        file,
        height,
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              feedbackText(title, 16, color: color, bold: true),
              const SizedBox(height: 12),
              feedbackText(
                body,
                file == '16069' ? 16 : 15,
                color: file == 'f583d'
                    ? const Color(0xff52657a)
                    : const Color(0xff182437),
                bold: file == '16069',
              ),
            ],
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: SvgPicture.asset(
            'assets/figma/revision_two/98c65.svg',
            fit: BoxFit.fill,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            feedbackSurface(
              '31d5e',
              86,
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 32, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '입실 안내로 돌아가기',
                      onPressed: () => widget.navigate('patientDelay'),
                      icon: SvgPicture.asset(
                        'assets/figma/revision_two/1c6ca.svg',
                        width: 21,
                        height: 18,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: feedbackText('테스트 결과', 16, bold: true),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    feedbackText('AI 사용성 피드백', 29, bold: true),
                    const SizedBox(height: 8),
                    feedbackText(
                      '입실 지연 · 환자 역할 테스트 예시',
                      16,
                      color: const Color(0xff52657a),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: feedbackSurface(
                        '9d7ea',
                        132,
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              feedbackText(
                                '변경된 입실 예상시간',
                                15,
                                color: Colors.white,
                                bold: true,
                              ),
                              const SizedBox(height: 8),
                              feedbackText(
                                range(c.expectedMin, c.expectedMax),
                                35,
                                color: Colors.white,
                                bold: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    card(
                      '16069',
                      96,
                      '실제 탐색 경로',
                      '홈 → 알림 → 입실 예상시간 안내',
                      color: const Color(0xff176cb5),
                    ),
                    card(
                      'f583d',
                      112,
                      '실제로 헷갈린 점',
                      '홈에는 수술 종료 예상만 보였어요.\n입실 지연은 읽음 알림에 있었어요.',
                    ),
                    card(
                      'f4d3f',
                      124,
                      '개선 제안',
                      '홈에도 입실 지연과 새 예상시간을\n표시하면 변경을 더 빨리 알 수 있어요.',
                      color: const Color(0xff8b4f21),
                    ),
                  ],
                ),
              ),
            ),
            feedbackSurface(
              '20c0c',
              112,
              Padding(
                padding: const EdgeInsets.all(24),
                child: InkWell(
                  onTap: () => widget.navigate('patientDelay'),
                  child: feedbackSurface(
                    'ec0ac',
                    52,
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          '확인',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget bubble(String value, {bool mine = false}) => Padding(
    padding: EdgeInsets.only(bottom: 12, left: mine ? 28 : 0),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: mine ? const Color(0xffe8f2ff) : _background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: text(value, 16),
    ),
  );
}
