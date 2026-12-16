import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/models/care_case.dart';
import '../../services/demo_store.dart';

/// Patient demo UI based on the Figma `app/with - ui.ux / 최종본` section
/// (1405:6737). Each screen follows the matching Figma frame; the case and
/// alert values still come from the existing authorised store.
class PatientFinalApp extends StatefulWidget {
  const PatientFinalApp({
    super.key,
    required this.store,
    required this.careCase,
    required this.screen,
    required this.navigate,
    this.now,
  });

  static const screens = {
    'patient',
    'patientSchedule',
    'surgery',
    'guidanceOverview',
    'guidance',
    'guidanceDetails',
    'guidanceUpdate',
    'guidancePreop',
    'guidanceRecovery',
    'guidanceInpatient',
    'guidanceSurgeryWard',
    'patientDelay',
    'patientAfterSchedule',
    'patientAlerts',
    'sharing',
  };

  final DemoStore store;
  final CareCase careCase;
  final String screen;
  final ValueChanged<String> navigate;
  final DateTime? now;

  @override
  State<PatientFinalApp> createState() => _PatientFinalAppState();
}

class _PatientFinalAppState extends State<PatientFinalApp> {
  static const _bg = Color(0xfff5f5f7);
  static const _blue = Color(0xff0066cc);
  static const _softBlue = Color(0xffe8f2ff);
  static const _ink = Color(0xff1d1d1f);
  static const _ink2 = Color(0xff202124);
  static const _ink3 = Color(0xff1c1c1f);
  static const _muted = Color(0xff6e6e73);
  static const _muted2 = Color(0xff5e5e63);
  static const _muted3 = Color(0xff6e737d);
  static const _brown = Color(0xff714437);
  static const _warning = Color(0xfffff4e8);
  static const _active = Color(0xffb54708);
  static const _danger = Color(0xffc71f24);

  /// Frames from the `앱 v4` family (02 일정, 03 안내, 04 보호자 공유).
  static const _v4Pages = {'patientSchedule', 'guidanceOverview', 'sharing'};

  bool large = true;
  bool allJourney = false;
  bool chatOpen = false;
  bool refreshing = false;
  bool readingAll = false;
  bool demoSharing = true;
  final shareItems = <String, bool>{
    '현재 단계': true,
    '예상 시간': true,
    '보호자 대기실 위치': true,
    '일정 변경 알림': false,
    '진단·수술명': false,
  };
  final chatInput = TextEditingController();
  String? selectedQuestion;
  Map<String, dynamic>? openedAlert;

  CareCase get c => widget.careCase;
  String get page => switch (widget.screen) {
    'guidanceDetails' || 'guidanceUpdate' => 'guidanceOverview',
    'patientAfterSchedule' => 'patientSchedule',
    'guidance' => switch (c.stage) {
      CareStage.recovery => 'guidanceRecovery',
      CareStage.ward ||
      CareStage.inpatient ||
      CareStage.discharged => 'guidanceInpatient',
      CareStage.surgery || CareStage.anesthesia => 'guidanceSurgeryWard',
      _ => 'guidancePreop',
    },
    _ => widget.screen,
  };
  bool get _v4 => _v4Pages.contains(page);

  @override
  void dispose() {
    chatInput.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PatientFinalApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.screen != widget.screen &&
        (widget.screen == 'patientAlerts' ||
            openedAlert != null &&
                widget.screen != _alertDestination(openedAlert!['screen']))) {
      openedAlert = null;
    }
  }

  double _size(double value) => value + (large ? 0 : -2);
  Widget _text(
    String value,
    double size, {
    Color color = _ink,
    FontWeight weight = FontWeight.w700,
    TextAlign? align,
    int? lines,
    double? height,
  }) => Text(
    value,
    maxLines: lines,
    overflow: lines == null ? null : TextOverflow.ellipsis,
    textAlign: align,
    style: TextStyle(
      fontFamily: 'NotoSansKR',
      fontSize: _size(size),
      height: height == null ? 1.35 : height / size,
      color: color,
      fontWeight: weight,
    ),
  );

  Widget _icon(String name, double size, {Color? color}) => SvgPicture.asset(
    'assets/figma/final_ui/$name.svg',
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );

  DateTime _seoul(DateTime value) =>
      value.toUtc().add(const Duration(hours: 9));
  String _clock(DateTime? value) {
    if (value == null) return '시간 확인 중';
    final t = _seoul(value);
    final minute = t.minute == 0 ? '' : ' ${t.minute}분';
    return '${t.hour < 12 ? '오전' : '오후'} ${t.hour % 12 == 0 ? 12 : t.hour % 12}시$minute';
  }

  String _range(DateTime? first, DateTime? last) =>
      first == null || last == null
      ? '예상시간 재산정 중'
      : '${_clock(first)}–${_clock(last)}';

  /// Keeps the whole range for the 84px schedule column without repeating
  /// the same 오전/오후 prefix.
  String _rangeColumn(DateTime? first, DateTime? last) {
    if (first == null || last == null) return '재산정 중';
    final start = _clock(first);
    final end = _clock(last);
    final samePeriod = start.substring(0, 2) == end.substring(0, 2);
    return '$start\n~${samePeriod ? end.substring(3) : end}';
  }

  String _date(DateTime date) {
    final t = _seoul(date);
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    return '${t.month}월 ${t.day}일 ${days[t.weekday - 1]}요일';
  }

  String _guidance(String key, [String fallback = '의료진 확인 중']) {
    final value = c.guidance[key]?.trim();
    return value == null || value.isEmpty ? fallback : value;
  }

  String get _stageName => switch (c.stage) {
    CareStage.preparing => '수술 전 준비',
    CareStage.moving || CareStage.waiting => '수술 전 대기',
    CareStage.entered => '수술실 입실',
    CareStage.anesthesia => '마취 준비',
    CareStage.surgery => '수술 진행',
    CareStage.recovery => '회복실 관찰',
    CareStage.ward => '병실 복귀',
    CareStage.inpatient => '입원 중',
    CareStage.discharged => '퇴원',
  };

  String get _nextStage => switch (c.stage) {
    CareStage.preparing => '수술 전 대기',
    CareStage.moving || CareStage.waiting => '수술실 입실',
    CareStage.entered => '마취 준비',
    CareStage.anesthesia => '수술 진행',
    CareStage.surgery => '회복실 관찰',
    CareStage.recovery => '병실 복귀',
    CareStage.ward => '입원 중',
    CareStage.inpatient => '퇴원',
    CareStage.discharged => '완료',
  };

  int get _journeyIndex => switch (c.stage) {
    CareStage.preparing => 0,
    CareStage.moving || CareStage.waiting => 1,
    CareStage.entered => 2,
    CareStage.anesthesia => 3,
    CareStage.surgery => 4,
    CareStage.recovery => 5,
    CareStage.ward => 6,
    CareStage.inpatient => 7,
    CareStage.discharged => 8,
  };

  List<Map<String, dynamic>> get _alerts =>
      widget.store.alerts.where((a) => a['case_id'] == c.id).toList();
  bool get _hasUnread => widget.store.hasUnreadAlerts(c.id);

  Future<void> _refresh() async {
    if (refreshing) return;
    setState(() => refreshing = true);
    try {
      await widget.store.refresh();
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  Future<void> _readAll() async {
    if (readingAll) return;
    setState(() => readingAll = true);
    for (final alert in _alerts.where(widget.store.isAlertUnread).toList()) {
      await widget.store.markAlertRead(alert);
      if (!mounted) return;
    }
    setState(() => readingAll = false);
  }

  String? _alertDestination(Object? route) => switch (route) {
    'patientDelay' => 'patientDelay',
    'patientAfterSchedule' => 'patientSchedule',
    'guidance' => 'guidancePreop',
    'surgery' => 'surgery',
    _ => null,
  };

  void _openAlert(Map<String, dynamic> alert) {
    final target = _alertDestination(alert['screen']);
    if (target == null) return;
    openedAlert = Map.of(alert);
    widget.navigate(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.screen == target) {
        unawaited(widget.store.markAlertRead(alert));
      }
    });
  }

  // ---------------------------------------------------------------- header

  /// `글씨 크기 / 기본·크게` (v3 frames, 110×54).
  Widget _fontControl() => Container(
    width: 110,
    height: 54,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xffd6dbe3)),
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0f001a33),
          offset: Offset(0, 2),
          blurRadius: 6,
        ),
      ],
    ),
    child: Row(
      children: [
        for (final bigger in [false, true]) ...[
          if (bigger) const SizedBox(width: 4),
          _fontButton(
            bigger,
            Stack(
              alignment: Alignment.center,
              children: [
                if (large == bigger) _icon('font_circle', 40),
                _text(
                  '가',
                  bigger ? 28 : 18,
                  color: large == bigger ? const Color(0xff1a73e8) : _muted,
                  height: 30,
                ),
              ],
            ),
            const Size(48, 48),
          ),
        ],
      ],
    ),
  );

  /// `글씨 크기 전환` (v4 frames: 02 일정, 03 안내, 04 보호자 공유).
  Widget _fontControlV4() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xffe3e3e8)),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final bigger in [false, true]) ...[
          if (bigger) const SizedBox(width: 4),
          _fontButton(
            bigger,
            Container(
              width: 48,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: large == bigger ? _softBlue : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: _text(
                '가',
                bigger ? 32 : 18,
                color: large == bigger ? _blue : _muted2,
                height: bigger ? 40 : 26,
              ),
            ),
            const Size(48, 44),
          ),
        ],
      ],
    ),
  );

  Widget _fontButton(bool bigger, Widget child, Size size) => Semantics(
    button: true,
    selected: large == bigger,
    label: bigger ? '큰 글씨' : '기본 글씨',
    child: InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => setState(() => large = bigger),
      child: SizedBox.fromSize(
        size: size,
        child: Center(child: child),
      ),
    ),
  );

  Widget _bell(double size) => IconButton(
    tooltip: _hasUnread ? '읽지 않은 알림' : '알림',
    padding: EdgeInsets.zero,
    constraints: BoxConstraints.tightFor(width: math.max(size, 40), height: 48),
    onPressed: () => widget.navigate('patientAlerts'),
    icon: size == 28
        ? _icon('bell_28', 28, color: _hasUnread ? _blue : null)
        : _icon('bell_24', 24, color: _hasUnread ? null : _ink),
  );

  Widget _brand() => _text('곁', 32, color: _blue, height: 40);

  /// `App Header` (v3): brand · 글씨 크기 · 알림, height 60.
  Widget _headerV3() => SizedBox(
    height: 60,
    child: Row(
      children: [
        if (page == 'patientAlerts') ...[
          Semantics(
            button: true,
            label: '이전 화면',
            child: InkWell(
              onTap: () => widget.navigate('patient'),
              child: SizedBox(
                width: 40,
                height: 48,
                child: Center(child: _brandArrow()),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        _brand(),
        const Spacer(),
        _fontControl(),
        const SizedBox(width: 4),
        _bell(24),
      ],
    ),
  );

  Widget _brandArrow() =>
      ExcludeSemantics(child: _text('←', 32, color: _blue, height: 40));

  /// `앱 v4 / 상단바`: brand · spacer · 글씨 크기 전환 · 알림.
  Widget _headerV4() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        _brand(),
        const Spacer(),
        _fontControlV4(),
        const SizedBox(width: 8),
        _bell(28),
      ],
    ),
  );

  String get _title => switch (page) {
    'patient' => '${c.name}님, 안녕하세요',
    'patientSchedule' => '오늘 일정',
    'surgery' => '나의 여정',
    'guidanceOverview' => '안내',
    'sharing' => '보호자와 나눌 정보',
    'patientAlerts' => '알림',
    'guidancePreop' => '수술 전 안내',
    'patientDelay' => '입실 예상시간 안내',
    'guidanceRecovery' => '회복실 단계 안내',
    'guidanceInpatient' => '입원·퇴원 단계 안내',
    'guidanceSurgeryWard' => '수술·병실 복귀 안내',
    _ => '안내',
  };

  String get _subtitle => switch (page) {
    'patient' => _date(widget.now ?? DateTime.now()),
    'patientSchedule' => '${_clock(c.updatedAt)} 갱신 · 예상 시간은 바뀔 수 있어요',
    'surgery' => '수술 준비부터 병실 회복까지 함께해요',
    'guidanceOverview' => '필요한 내용을 한곳에서 확인하세요',
    'sharing' => '켠 항목만 보호자에게 보여요',
    'patientAlerts' =>
      _alerts.any(widget.store.isAlertUnread) ? '단계·일정 변경 알림' : '모든 알림을 읽었어요',
    'guidancePreop' => '수술 전 준비부터 마취 준비까지',
    'patientDelay' => '간호사가 안내한 변경 사항이에요',
    'guidanceRecovery' => '수술 종료 후 회복실에서 관찰 중이에요',
    'guidanceInpatient' => '입원 중부터 퇴원 전까지',
    'guidanceSurgeryWard' => '수술 진행부터 병실 복귀까지',
    _ => '',
  };

  /// `다시 갱신 · 갱신 시각`: time label followed by Lucide refresh-cw.
  Widget _refreshButton() => Semantics(
    button: true,
    label: '최신 정보 다시 갱신',
    child: InkWell(
      onTap: refreshing ? null : _refresh,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 30, minWidth: 48),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _text(
              refreshing ? '갱신 확인 중' : _clock(c.updatedAt),
              refreshing ? 13 : 12,
              color: _muted,
              weight: FontWeight.w500,
              lines: 1,
            ),
            const SizedBox(width: 5),
            _icon('refresh_20', 20),
          ],
        ),
      ),
    ),
  );

  /// `Heading` (v3 frames).
  Widget _headingV3() {
    final home = page == 'patient';
    final titleSize = home
        ? 22.0
        : {'surgery', 'patientAlerts', 'guidancePreop'}.contains(page)
        ? 34.0
        : 25.0;
    final unread = _alerts.any(widget.store.isAlertUnread);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _text(
                _title,
                titleSize,
                color: _ink,
                height: home ? 34 : 42,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 5, left: 8),
              child: _refreshButton(),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: home
                  ? _text(
                      _subtitle,
                      17,
                      color: _muted,
                      weight: FontWeight.w500,
                      height: 24,
                    )
                  : _text(_subtitle, 20, color: _muted, height: 24),
            ),
            if (page == 'patientAlerts') ...[
              const SizedBox(width: 8),
              Semantics(
                button: unread,
                child: Material(
                  color: const Color(0xffe5f6ff),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: unread && !readingAll ? _readAll : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 120,
                        minHeight: 36,
                      ),
                      child: Center(
                        widthFactor: 1,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: _text(
                            unread
                                ? (readingAll ? '읽는 중' : '한 번에 읽기')
                                : '모두 읽음',
                            15,
                            color: _blue,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// `제목` (v4 frames).
  Widget _headingV4() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _text(_title, 32, height: 46),
      const SizedBox(height: 6),
      _text(
        _subtitle,
        switch (page) {
          'patientSchedule' => 16,
          'guidanceOverview' => 18,
          _ => 19,
        },
        color: _muted2,
        weight: FontWeight.w500,
        height: 26,
      ),
    ],
  );

  // ----------------------------------------------------------------- cards

  /// `Information Card`: title / value / detail with a 16px inset.
  Widget _card(
    String title,
    String value, {
    String? detail,
    bool warning = false,
    bool blueValue = false,
    FontWeight detailWeight = FontWeight.w700,
    double titleSize = 18,
    double valueSize = 24,
    double detailSize = 18,
    VoidCallback? onTap,
  }) => Material(
    color: warning ? _warning : Colors.white,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text(
              title,
              titleSize,
              color: warning ? _brown : _muted,
              height: 22,
            ),
            const SizedBox(height: 8),
            _text(
              value,
              valueSize,
              color: warning
                  ? _brown
                  : blueValue
                  ? _blue
                  : _ink,
              height: valueSize > 24 ? 35 : 30,
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              _text(
                detail,
                detailSize,
                color: warning
                    ? _brown
                    : blueValue
                    ? _blue
                    : _muted,
                weight: detailWeight,
                height: 22,
              ),
            ],
          ],
        ),
      ),
    ),
  );

  List<Widget> _gap(List<Widget> children, double gap) => [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) SizedBox(height: gap),
      children[i],
    ],
  ];

  // ------------------------------------------------------------------ home

  Widget _home() {
    final latest = _alerts.isEmpty ? null : _alerts.first;
    final unread = latest != null && widget.store.isAlertUnread(latest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        _card(
          '최신 알림',
          latest == null ? '새 알림이 없어요' : '새 안내가 있어요',
          detail: '알림 확인 >',
          warning: unread,
          titleSize: 16,
          valueSize: 28,
          detailSize: 16,
          onTap: () => widget.navigate('patientAlerts'),
        ),
        _journeyCard(),
        _homeTasks(),
      ], 20),
    );
  }

  /// `나의 여정 / 현재·다음 단계`.
  Widget _journeyCard() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => widget.navigate('surgery'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 38, child: _text('나의 여정', 23, height: 32)),
            const SizedBox(height: 7),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _text(
                        '현재 단계',
                        15,
                        color: _blue,
                        weight: FontWeight.w500,
                        height: 22,
                      ),
                      const SizedBox(height: 3),
                      _text(_stageName, 22, color: _blue, height: 30),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _text(
                        '다음 단계',
                        15,
                        color: _muted,
                        weight: FontWeight.w500,
                        height: 22,
                        align: TextAlign.right,
                      ),
                      const SizedBox(height: 3),
                      _text(
                        _nextStage,
                        20,
                        color: const Color(0xff171717),
                        height: 30,
                        align: TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label: '여정 진행 ${_journeyIndex + 1}/9단계',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: (_journeyIndex + 1) / 9,
                  minHeight: 10,
                  backgroundColor: const Color(0xffd9e1e8),
                  color: const Color(0xff1683de),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _text('나의 여정 보기 ›', 15, color: _blue, height: 24),
          ],
        ),
      ),
    ),
  );

  /// `내가 할 일`.
  Widget _homeTasks() {
    final done = widget.store.acknowledgements[c.id] == c.version;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _text('내가 할 일', 23, color: _ink2, height: 30),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 36,
                child: _text('할 일', 15, color: _blue, height: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _text('보호자 대기 위치 공유', 19, color: _ink2, height: 28),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 36,
                child: _text(
                  done ? '완료' : '할 일',
                  15,
                  color: done ? _muted : _blue,
                  height: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _text(
                  '금식 안내 확인',
                  done ? 17 : 19,
                  color: done ? _muted : _ink2,
                  weight: done ? FontWeight.w500 : FontWeight.w700,
                  height: done ? 26 : 28,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// `AI 안내 · 고정 버튼` (112×38).
  Widget _aiButton() => Semantics(
    button: true,
    label: 'AI 안내 열기',
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2e003366),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Material(
        color: _blue,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => setState(() => chatOpen = true),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 112, minHeight: 38),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _icon('ai_22', 22),
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: _text('AI 안내', 18, color: Colors.white, height: 24),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  // -------------------------------------------------------------- schedule

  /// `앱 v4 / 보기 전환`.
  Widget _segmented(
    List<String> labels,
    int selected,
    ValueChanged<int> onSelect,
  ) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xffeef0f3),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          if (index > 0) const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              selected: selected == index,
              button: true,
              child: InkWell(
                onTap: () => onSelect(index),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == index
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: selected == index
                        ? const [
                            BoxShadow(
                              color: Color(0x14000000),
                              offset: Offset(0, 1),
                              blurRadius: 4,
                            ),
                          ]
                        : null,
                  ),
                  child: _text(
                    labels[index],
                    19,
                    color: selected == index ? _ink : _muted2,
                    weight: selected == index
                        ? FontWeight.w700
                        : FontWeight.w500,
                    height: 27,
                    align: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _schedule() {
    final current = switch (c.stage) {
      CareStage.preparing || CareStage.moving || CareStage.waiting => 0,
      CareStage.entered || CareStage.anesthesia => 1,
      CareStage.surgery => 2,
      CareStage.recovery => 3,
      _ => 4,
    };
    final rows = <(String, String, String)>[
      ('확인 중', '수술 전 준비', _guidance('patient_waiting_room', '대기 장소 확인 중')),
      (_rangeColumn(c.expectedMin, c.expectedMax), '수술실 입실', c.roomLabel),
      (_rangeColumn(c.surgeryMin, c.surgeryMax), '수술 끝', c.roomLabel),
      ('확인 중', '회복실 관찰', _guidance('recovery_location', '회복실')),
      if (c.guidance['medication']?.trim().isNotEmpty == true)
        ('확인 중', '복약 안내', _guidance('medication')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _segmented(
          ['오늘', '전체 여정'],
          allJourney ? 1 : 0,
          (index) => setState(() => allJourney = index == 1),
        ),
        const SizedBox(height: 16),
        if (allJourney)
          _journeyTimeline()
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++)
                  _scheduleRow(rows[i], i == current, i < current),
              ],
            ),
          ),
      ],
    );
  }

  /// `일정 / …` row: 84px time column, title and `가야 할 곳`.
  Widget _scheduleRow((String, String, String) row, bool now, bool past) {
    final color = now ? _brown : _muted2;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: now
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: _text(
              now ? '지금' : row.$1,
              19,
              color: color,
              weight: now ? FontWeight.w900 : FontWeight.w700,
              height: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _text(
                  row.$2,
                  19,
                  color: now
                      ? _brown
                      : past
                      ? _muted2
                      : _ink,
                  height: 27,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _icon('pin_18', 18, color: now ? _brown : null),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _text(
                        row.$3,
                        19,
                        color: color,
                        weight: FontWeight.w500,
                        height: 27,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (now)
            Positioned(
              left: -8,
              right: -8,
              top: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _warning,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          content,
        ],
      ),
    );
  }

  /// `Surgery timeline` (05 · 나의 여정).
  Widget _journeyTimeline() {
    const names = [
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
    final active = _journeyIndex;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (var i = 0; i < names.length; i++)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 55.33),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: i == 0 ? 27 : 0,
                            bottom: i == names.length - 1 ? 27 : 0,
                            left: 15.5 - 1,
                            width: 2,
                            child: const ColoredBox(color: Color(0xffc9d8d3)),
                          ),
                          Positioned(
                            left: 10,
                            child: _icon(
                              i < active
                                  ? 'step_done'
                                  : i == active
                                  ? 'step_active'
                                  : 'step_upcoming',
                              13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _text(
                          names[i],
                          i == active ? 24 : 22,
                          color: i == active
                              ? _active
                              : i > active
                              ? _muted
                              : _ink,
                          height: 30,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _text(
                        i < active
                            ? '완료'
                            : i == active
                            ? '진행 중'
                            : '예정',
                        i == active ? 22 : 20,
                        color: i < active
                            ? const Color(0xff3f4040)
                            : i == active
                            ? _active
                            : _muted,
                        height: 28,
                        align: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- guidance

  Widget _guidanceOverview() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: _gap([
      _overviewTile(
        '수술방 · 보호자 대기',
        '${c.roomLabel} · 이동 전 간호사에게 확인\n보호자 대기실: ${_guidance('guardian_waiting_room', '확인 중')}',
        () => widget.navigate('guidanceSurgeryWard'),
      ),
      _overviewTile(
        '수술 전 준비',
        '금식·물 허용·검사 순서와 장소를 확인하세요.',
        () => widget.navigate('guidancePreop'),
        warning: true,
      ),
      _overviewTile(
        '회복실 · 면회',
        '의료진이 깨어남을 확인해요.\n면회는 병실로 돌아간 뒤 가능해요.',
        () => widget.navigate('guidanceRecovery'),
      ),
      _overviewTile(
        '입원 · 퇴원',
        '${_guidance('medication', '복약 확인 중')} · ${_guidance('infusion', '수액 확인 중')}\n회진 ${c.meeting} · 예상 시간은 바뀔 수 있어요.',
        () => widget.navigate('guidanceInpatient'),
        bodySize: 18,
      ),
    ], 16),
  );

  Widget _overviewTile(
    String title,
    String body,
    VoidCallback onTap, {
    bool warning = false,
    double bodySize = 17,
  }) => Material(
    color: warning ? _warning : Colors.white,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text(title, 23, color: warning ? _brown : _ink3, height: 31),
            SizedBox(height: warning ? 16 : 12),
            _text(
              body,
              bodySize,
              color: warning ? _brown : _muted3,
              weight: FontWeight.w500,
              height: bodySize + 7,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _detail() => switch (page) {
    'guidancePreop' => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        _card(
          '수술 관련 정보',
          c.surgeonName == null && c.departmentCode == null
              ? '담당의 · 진료과 확인 중'
              : '${c.surgeonName ?? '담당의 확인 중'} · ${c.departmentCode ?? '진료과 확인 중'}',
          detail: '확인된 내용이 등록되면 보여드려요.',
        ),
        _card(
          '수술방 안내',
          c.roomNumber == null ? '배정 수술방 확인 중' : c.roomLabel,
          detail: '이동 전 간호사에게 확인해 주세요.',
        ),
        _card(
          '금식 안내',
          _guidance('fasting_start', _guidance('fasting', '금식 시간 확인 중')),
          detail: '물 허용 여부도 의료진에게 확인해 주세요.',
          warning: true,
        ),
        if (c.guidance['water'] != null) _card('물 허용', _guidance('water')),
        if (c.guidance['medication'] != null)
          _card('복약 안내', _guidance('medication')),
        _card(
          '마취 전 대기 장소',
          _guidance('pre_anesthesia_location', '대기 장소 확인 중'),
          detail: '이동 전 간호사 안내를 확인해 주세요.',
        ),
      ], 20),
    ),
    'patientDelay' => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        _card(
          '입실 예상시간 안내',
          '${_range(c.expectedMin, c.expectedMax)} 예상',
          detail: '확정 시간은 의료진 확인 후 안내합니다.',
        ),
        _card(
          '일정 지연 안내',
          c.message,
          detail: '변경이 생기면 확인된 내용으로 다시 알려드려요.',
          detailWeight: FontWeight.w400,
          warning: true,
        ),
        _card(
          '다음 안내',
          '수술 진행 상태 확인',
          detail: '오늘 일정 화면에서 최신 상태를 확인해 주세요.',
          onTap: () => widget.navigate('patientSchedule'),
        ),
      ], 20),
    ),
    'guidanceRecovery' => _card('현재 단계', '회복실에서 관찰 중', warning: true),
    'guidanceInpatient' => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        _card('복약 안내', _guidance('medication', '의료진 확인 중')),
        _card(
          '회진·면담 안내',
          c.roundsMin == null
              ? '회진 시간 재확인 중'
              : _range(c.roundsMin, c.roundsMax),
          warning: true,
        ),
        _card(
          '수액 안내',
          _guidance('infusion', '의료진 확인 중'),
          detail: '예상 시간은 달라질 수 있어요.',
        ),
      ], 20),
    ),
    'guidanceSurgeryWard' => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        _card('수술 일정 안내', '예상시간 재확인 중', detail: '변동 가능', warning: true),
        _card(
          '수술방 안내',
          c.roomNumber == null ? '배정 수술방 확인 중' : c.roomLabel,
          detail: '이동 전 간호사에게 확인해 주세요.',
          blueValue: true,
        ),
        _card(
          '환자 대기실 안내',
          _guidance('patient_waiting_room', '대기 위치 확인 중'),
          detail: '의료진이 확인한 장소를 안내합니다.',
          blueValue: true,
        ),
        _card(
          '보호자 대기실 안내',
          _guidance('guardian_waiting_room', '보호자 대기 위치 확인 중'),
          detail: '공유 동의가 유효할 때만 표시합니다.',
          blueValue: true,
        ),
      ], 20),
    ),
    _ => const SizedBox.shrink(),
  };

  // --------------------------------------------------------------- sharing

  Widget _whiteBox(Widget child) => Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );

  Widget _sharing() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _whiteBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text('연결된 보호자', 20, color: _ink3, height: 26),
            const SizedBox(height: 8),
            _text(
              '가상보호자 A · 시연용 공유(실제 전송 없음)',
              17,
              color: _muted3,
              weight: FontWeight.w500,
              height: 24,
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _whiteBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text('보여줄 정보', 20, color: _ink3, height: 26),
            const SizedBox(height: 14),
            for (final label in shareItems.keys) _shareRow(label),
            const SizedBox(height: 20),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Material(
        color: const Color(0xffe8edf5),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('보호자 화면 미리보기'),
              content: const Text('시연용 공개 항목만 보호자 화면에 표시됩니다.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('닫기'),
                ),
              ],
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: _text('보호자 화면 미리보기', 17, color: _ink3, height: 24),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          button: demoSharing,
          child: InkWell(
            onTap: demoSharing ? _confirmStopSharing : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: _text(
                  demoSharing ? '공유 멈추기' : '공유가 중지되었습니다',
                  16,
                  color: _danger,
                  height: 24,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  /// `공유 상태 · …` row with a 94×34 pill.
  Widget _shareRow(String label) {
    final locked = label == '진단·수술명';
    final on = demoSharing && shareItems[label]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 23),
      child: Row(
        children: [
          Expanded(child: _text(label, 17, color: _ink3, height: 24)),
          const SizedBox(width: 10),
          Semantics(
            toggled: on,
            enabled: !locked && demoSharing,
            label: '$label 보호자 공유',
            child: InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: locked || !demoSharing
                  ? null
                  : () => setState(() => shareItems[label] = !on),
              child: Container(
                constraints: const BoxConstraints(minWidth: 94, minHeight: 34),
                padding: const EdgeInsets.symmetric(horizontal: 7),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? const Color(0xff0573e5) : const Color(0xffe8edf5),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: _text(
                  locked
                      ? '공유 안 함'
                      : on
                      ? '공유'
                      : '끔',
                  15,
                  color: on ? Colors.white : _muted3,
                  height: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// `공유 중지 확인 팝업 · 오버레이`.
  Future<void> _confirmStopSharing() async {
    Widget button(
      String label,
      Color bg,
      Color fg,
      bool value, {
      Color? line,
    }) => Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: line == null ? BorderSide.none : BorderSide(color: line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pop(context, value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Center(child: _text(label, 18, color: fg, height: 26)),
        ),
      ),
    );
    final stop = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x6b000000),
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _text(
                  '공유를 멈추시겠습니까?',
                  22,
                  color: _ink2,
                  align: TextAlign.center,
                  height: 30,
                ),
                const SizedBox(height: 25),
                _text(
                  '보호자에게 일정과 상태 안내가\n더 이상 전달되지 않아요.',
                  18,
                  color: _muted2,
                  align: TextAlign.center,
                  height: 26,
                ),
                const SizedBox(height: 25),
                button(
                  '계속 공유',
                  _softBlue,
                  _blue,
                  false,
                  line: const Color(0xffd5e7fa),
                ),
                const SizedBox(height: 12),
                button('공유 멈추기', _warning, _brown, true),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && stop == true) setState(() => demoSharing = false);
  }

  // ---------------------------------------------------------------- alerts

  Widget _alertList() {
    if (_alerts.isEmpty) {
      return _card('알림', '새 알림이 없어요', detail: '확인된 변경이 있으면 이곳에 표시돼요.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _gap([
        for (final alert in _alerts)
          _card(
            '${widget.store.isAlertUnread(alert) ? '새 알림' : '읽음'} · ${switch (alert['screen']) {
              'guidance' => '안내 변경',
              'patientDelay' => '입실 지연',
              'patientAfterSchedule' => '일정 변경',
              _ => '단계 변경',
            }} · ${_clock(DateTime.tryParse(alert['created_at'] as String? ?? ''))} 갱신',
            alert['title'] as String? ?? '변경된 내용 확인',
            warning: widget.store.isAlertUnread(alert),
            onTap: () => _openAlert(alert),
          ),
        if (widget.store.alertReadError != null)
          _card('읽음 저장 확인', widget.store.alertReadError!),
      ], 20),
    );
  }

  // ------------------------------------------------------------ navigation

  int get _tab => switch (page) {
    'patient' || 'patientDelay' => 0,
    'patientSchedule' || 'surgery' => 1,
    'sharing' => 3,
    _ => 2,
  };

  static const _tabLabels = ['홈', '일정', '안내', '보호자 공유'];
  static const _tabRoutes = [
    'patient',
    'patientSchedule',
    'guidanceOverview',
    'sharing',
  ];

  Widget _tabButton(int i, {required Widget icon, required Widget label}) =>
      Expanded(
        child: Semantics(
          button: true,
          selected: _tab == i,
          label: _tabLabels[i],
          child: InkWell(
            borderRadius: BorderRadius.circular(_v4 ? 14 : 0),
            onTap: () => widget.navigate(_tabRoutes[i]),
            child: Container(
              constraints: const BoxConstraints(minHeight: 68),
              padding: _v4
                  ? const EdgeInsets.symmetric(horizontal: 4, vertical: 14)
                  : const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              decoration: BoxDecoration(
                color: _tab == i ? _softBlue : Colors.transparent,
                borderRadius: BorderRadius.circular(_v4 ? 14 : 0),
              ),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [icon, const SizedBox(height: 4), label],
                ),
              ),
            ),
          ),
        ),
      );

  /// `Bottom navigation` (v3) and `하단 탐색` (v4).
  Widget _navigation() {
    if (_v4) {
      const icons = ['tab_house', 'tab_calendar', 'tab_book_open', 'tab_users'];
      return Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xffececef))),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              _tabButton(
                i,
                icon: _icon(icons[i], 28, color: _tab == i ? _blue : null),
                label: _text(
                  _tabLabels[i],
                  i == 3 ? 14 : 16,
                  color: _tab == i ? _blue : _muted2,
                  weight: _tab == i ? FontWeight.w700 : FontWeight.w500,
                  align: TextAlign.center,
                  height: i == 3 ? 20 : 22,
                ),
              ),
            ],
          ],
        ),
      );
    }
    const icons = [
      'nav_house',
      'nav_list_checks',
      'nav_map_pin',
      'nav_shield_check',
    ];
    return Container(
      constraints: const BoxConstraints(minHeight: 105),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            _tabButton(
              i,
              icon: _icon(icons[i], 24, color: _tab == i ? _blue : null),
              label: _text(
                _tabLabels[i],
                i == 3 && page == 'patient' ? 14 : 16,
                color: _tab == i ? _blue : _muted,
                align: TextAlign.center,
                height: 20,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // -------------------------------------------------------------------- AI

  String _answer(String question) {
    if (question.contains('금식')) {
      return '등록된 안내 · ${_guidance('fasting_start', _guidance('fasting', '아직 등록된 금식 안내가 없어요. 의료진에게 확인해 주세요.'))}';
    }
    if (question.contains('물')) {
      return '등록된 안내 · ${_guidance('water', '아직 등록된 물 안내가 없어요. 의료진에게 확인해 주세요.')}';
    }
    if (question.contains('수술 예상')) {
      return c.surgeryMin == null
          ? '수술 예상시간을 확인 중이에요. 확인된 내용은 일정에서 알려드려요.'
          : '수술 예상 종료는 ${_range(c.surgeryMin, c.surgeryMax)}예요. 달라질 수 있어요.';
    }
    if (question.contains('회진')) {
      return c.roundsMin == null
          ? '회진 시간을 재확인 중이에요. 변경 사유는 의료진에게 확인해 주세요.'
          : '회진 예상은 ${_range(c.roundsMin, c.roundsMax)}예요.';
    }
    if (question.contains('면담')) {
      return '면담 일정은 ${c.meeting}이에요. 변경되면 안내에서 확인할 수 있어요.';
    }
    return '등록된 안내에서 확인할 수 없는 질문이에요. 진료·치료 내용은 의료진에게 확인해 주세요.';
  }

  Widget _bubble(String text, {bool mine = false}) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.center,
    child: Container(
      width: mine ? null : double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: mine ? _softBlue : _bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: _text(
        text,
        18,
        color: mine ? _blue : _ink,
        align: mine ? TextAlign.right : TextAlign.center,
        height: 24,
      ),
    ),
  );

  /// `11 · AI 안내` dialog panel.
  Widget _chatOverlay() => Positioned.fill(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final top = constraints.maxHeight >= 860 ? 152.0 : 24.0;
        final panel = constraints.maxHeight - top - 12;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => chatOpen = false),
                child: const ColoredBox(color: Color(0x3d000d1a)),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              top: top,
              bottom: 12,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 52,
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _softBlue,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _icon('ai_22', 22, color: _blue),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _text('곁 AI 안내', 24, height: 30, lines: 1),
                                  _text(
                                    '정해진 답변으로 안내해요',
                                    14,
                                    color: _muted,
                                    height: 18,
                                    lines: 1,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Tooltip(
                              message: 'AI 안내 닫기',
                              child: Material(
                                color: _bg,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => setState(() => chatOpen = false),
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Center(child: _icon('close_20', 20)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _fontControl(),
                      ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(80, panel - 488),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _gap([
                            _bubble('안녕하세요. 곁 AI 안내예요.\n궁금한 항목을 아래에서 선택해 주세요.'),
                            if (selectedQuestion != null) ...[
                              _bubble(selectedQuestion!, mine: true),
                              _bubble(_answer(selectedQuestion!)),
                            ],
                          ], 12),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _text(
                        '질문을 고른 뒤 전송해 주세요',
                        16,
                        color: _muted,
                        align: TextAlign.center,
                        height: 20,
                      ),
                      for (final question in [
                        '수술 예상시간을 알려주세요',
                        '회진 일정이 왜 바뀌었나요?',
                        '면담 일정은 언제인가요?',
                      ]) ...[
                        const SizedBox(height: 8),
                        Material(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xffc7dbf5)),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() {
                              chatInput.text = question;
                              chatInput.selection = TextSelection.collapsed(
                                offset: question.length,
                              );
                            }),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 42),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: _text(
                                    question,
                                    16,
                                    color: _blue,
                                    align: TextAlign.center,
                                    height: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: chatInput,
                              onChanged: (_) => setState(() {}),
                              maxLength: 200,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: _size(16),
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                              decoration: InputDecoration(
                                hintText: '메시지를 입력해 주세요',
                                hintStyle: TextStyle(
                                  fontFamily: 'NotoSansKR',
                                  fontSize: _size(16),
                                  fontWeight: FontWeight.w700,
                                  color: _muted,
                                ),
                                counterText: '',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 15,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xffd1d6de),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(color: _blue),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: chatInput.text.trim().isEmpty
                                  ? const Color(0xffedf0f4)
                                  : _blue,
                              foregroundColor: chatInput.text.trim().isEmpty
                                  ? _muted
                                  : Colors.white,
                              minimumSize: const Size(56, 52),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: TextStyle(
                                fontFamily: 'NotoSansKR',
                                fontSize: _size(16),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () {
                              final question = chatInput.text.trim();
                              if (question.isEmpty) return;
                              setState(() {
                                selectedQuestion = question;
                                chatInput.clear();
                              });
                            },
                            child: const Text('전송'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _text(
                        '추천 질문 입력·전송을 시연합니다.\n진료·치료 판단은 의료진에게 문의해 주세요.',
                        14,
                        color: _muted,
                        align: TextAlign.center,
                        height: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  // ----------------------------------------------------------------- build

  double get _contentTop => switch (page) {
    'patient' => 0,
    'surgery' => 20,
    'guidancePreop' => 8,
    _ => 28,
  };

  @override
  Widget build(BuildContext context) {
    final showNav = page != 'patientAlerts';
    return ColoredBox(
      color: _bg,
      child: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: _v4
                      ? const EdgeInsets.fromLTRB(24, 12, 24, 4)
                      : const EdgeInsets.fromLTRB(24, 36, 24, 4),
                  child: _v4
                      ? _headerV4()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _headerV3(),
                            const SizedBox(height: 4),
                            _headingV3(),
                          ],
                        ),
                ),
                Expanded(
                  child: ListView(
                    key: ValueKey('final-scroll-$page'),
                    padding: _v4
                        ? EdgeInsets.fromLTRB(
                            page == 'patientSchedule' ? 24 : 20,
                            12,
                            page == 'patientSchedule' ? 24 : 20,
                            24,
                          )
                        : EdgeInsets.fromLTRB(
                            24,
                            _contentTop,
                            24,
                            page == 'patient' ? 80 : 24,
                          ),
                    children: [
                      if (_v4) ...[_headingV4(), const SizedBox(height: 16)],
                      if (openedAlert != null && page != 'patientAlerts') ...[
                        _card(
                          '선택한 알림',
                          openedAlert!['title'] as String? ?? '변경된 내용',
                          detail: '아래는 현재 확인된 최신 정보입니다.',
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (page == 'patient') _home(),
                      if (page == 'patientSchedule') _schedule(),
                      if (page == 'surgery') ...[
                        _text(
                          '${_clock(c.updatedAt)} 갱신 · 변경 시 자동 갱신',
                          16,
                          color: _muted,
                          height: 22,
                        ),
                        const SizedBox(height: 12),
                        _journeyTimeline(),
                      ],
                      if (page == 'guidanceOverview') _guidanceOverview(),
                      if (page == 'sharing') _sharing(),
                      if (page == 'patientAlerts') _alertList(),
                      if ({
                        'guidancePreop',
                        'patientDelay',
                        'guidanceRecovery',
                        'guidanceInpatient',
                        'guidanceSurgeryWard',
                      }.contains(page))
                        _detail(),
                    ],
                  ),
                ),
                if (showNav) _navigation(),
              ],
            ),
            if (page == 'patient')
              Positioned(right: 40, bottom: 123, child: _aiButton()),
            if (chatOpen) _chatOverlay(),
          ],
        ),
      ),
    );
  }
}
