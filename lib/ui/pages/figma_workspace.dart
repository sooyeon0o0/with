import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/models/care_case.dart';
import '../../core/models/patient_update.dart';
import '../../services/demo_store.dart';
import '../common/connection_notice.dart';
import '../common/seoul_date_time_field.dart';
import '../common/staff_modal.dart';
import 'dashboard.dart';
import 'figma_patient.dart';

class RoomChangeDialog extends StatefulWidget {
  const RoomChangeDialog({
    super.key,
    required this.store,
    required this.careCase,
  });
  final DemoStore store;
  final CareCase careCase;
  @override
  State<RoomChangeDialog> createState() => _RoomChangeDialogState();
}

class _RoomChangeDialogState extends State<RoomChangeDialog> {
  bool get editable => widget.store.cases.any(
    (c) => c.id == widget.careCase.id && c.stage.canChangeRoom,
  );
  int? destination;
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    destination =
        widget.store.rooms.any((r) => r['number'] == widget.careCase.roomNumber)
        ? widget.careCase.roomNumber
        : null;
  }

  Future<void> save() async {
    final room = destination;
    if (saving ||
        !editable ||
        room == null ||
        room == widget.careCase.roomNumber) {
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    await widget.store.save(
      () => widget.store.repository.changeRoom(widget.careCase, room),
    );
    if (!mounted) return;
    if (widget.store.error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        saving = false;
        error = '변경하지 못했습니다. 최신 환자 정보와 방 운영 상태를 확인한 뒤 다시 시도해 주세요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final c = widget.careCase;
      final current = c.roomNumber;
      final picked = destination != null && destination != current;
      return StaffModal(
        title: '수술방 변경',
        subtitle: staffSubtitle(c),
        width: 480,
        busy: saving,
        primaryLabel: saving ? '변경 중…' : '변경하고 환자에게 반영',
        onPrimary: editable && picked ? save : null,
        children: [
          StaffStatRow(
            StaffStat('현재 배정', c.roomLabel),
            StaffStat(
              '변경 후',
              picked ? '$destination번 수술방' : '선택 전',
              highlight: picked,
            ),
          ),
          const StaffLabel('변경할 수술방'),
          Wrap(
            key: const ValueKey('destination-room'),
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final room
                  in [...widget.store.rooms]..sort(
                    (a, b) =>
                        (a['number'] as int).compareTo(b['number'] as int),
                  ))
                _roomChip(room['number'] as int, room, current),
            ],
          ),
          StaffNotice(
            editable
                ? '선택한 방의 마지막 순서로 배정되며 환자 앱에도 바로 반영됩니다. 입실 이후에는 변경할 수 없어요.'
                : '입실 이후에는 수술방을 변경할 수 없습니다.',
            warning: !editable,
          ),
          if (error != null) StaffNotice(error!, warning: true),
        ],
      );
    },
  );

  Widget _roomChip(int n, Map<String, dynamic> room, int? current) {
    final open = room['is_open'] == true;
    final selected = n == destination && n != current;
    return StaffChip(
      key: ValueKey('room-option-$n'),
      width: 100,
      label: '$n번',
      sub: !open
          ? '미개설'
          : selected
          ? '선택'
          : n == current
          ? '현재'
          : room['is_cleaning'] == true
          ? '소독 중'
          : '운영 중',
      selected: selected,
      onTap: saving || !editable || !open
          ? null
          : () => setState(() => destination = n),
    );
  }
}

class FigmaWorkspace extends StatefulWidget {
  const FigmaWorkspace({super.key, required this.store});
  final DemoStore store;
  @override
  State<FigmaWorkspace> createState() => _FigmaWorkspaceState();
}

class _FigmaWorkspaceState extends State<FigmaWorkspace> {
  String patientPage = 'patient', webPage = 'home';
  bool showPatientPreview = true;
  String? selectedCaseId;
  String searchQuery = '';
  String patientView = '오늘 수술';
  int weekOffset = 0;
  int detailTab = 0;
  final tableScroll = ScrollController();
  DemoStore get store => widget.store;
  @override
  void dispose() {
    tableScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Column(
      children: [
        if (store.localPreview && store.previewRoleSwitch)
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
                        store.previewRoleSwitch &&
                        showPatientPreview &&
                        constraints.maxWidth >= 1500;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: ColorScheme.fromSeed(
                                seedColor: const Color(0xff0b6fb8),
                              ),
                            ),
                            child: _web(context),
                          ),
                        ),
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
        webPage = 'home';
        selectedCaseId = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('시연을 처음부터 시작했습니다.')));
    }
  }

  // ---------------------------------------------------------------------
  // Figma `web/with -ui ux / 최종본` (1423:10317) shared tokens and parts.

  static const _ink = Color(0xff17212f);
  static const _ink2 = Color(0xff263238);
  static const _slate = Color(0xff334155);
  static const _sub = Color(0xff536273);
  static const _line = Color(0xffd6dde5);
  static const _frame = Color(0xffdddddd);
  static const _brand = Color(0xff0b6fb8);
  static const _blue = Color(0xff0066cc);
  static const _tint = Color(0xffe7f2fb);
  static const _red = Color(0xffb42318);
  static const _webIcons = 'assets/figma/final_ui/web';

  /// Status palette from `웹v2 / 상태 배지` (text is always shown with the
  /// colour so the state is never carried by colour alone).
  static const _status = {
    'progress': (Color(0xffe1efe5), Color(0xff326749), '수술 중'),
    'wait': (Color(0xfffff1cc), Color(0xff89651c), '수술 대기'),
    'done': (Color(0xfff2e4d7), Color(0xff6e4b2d), '수술 종료'),
    'delay': (Color(0xfffbe1e1), Color(0xffb43b3b), '지연'),
    'info': (Color(0xffdce9f7), Color(0xff345f91), '확인 중'),
  };

  bool _delayed(CareCase c) =>
      c.message.contains('지연') || c.message.contains('늦');

  String _statusKey(CareCase c) {
    if (_delayed(c) && c.stage.index < CareStage.surgery.index) return 'delay';
    if (c.stage == CareStage.surgery) {
      return c.surgeryMin == null ? 'info' : 'progress';
    }
    return c.stage.index < CareStage.surgery.index ? 'wait' : 'done';
  }

  DateTime _kst(DateTime value) => value.toUtc().add(const Duration(hours: 9));

  String _korClock(DateTime value, {bool period = true}) {
    final t = _kst(value);
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute == 0 ? '' : ' ${t.minute}분';
    return '${period ? (t.hour < 12 ? '오전 ' : '오후 ') : ''}$hour시$minute';
  }

  String _korRange(DateTime? first, DateTime? last) {
    if (first == null || last == null) return '예상시간 재산정 중';
    return '${_korClock(first)}~${_korClock(last)}';
  }

  String _ymd(DateTime value) {
    final t = _kst(value);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}';
  }

  Text _t(
    String value,
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = Colors.black,
    TextAlign? align,
    int? lines,
  }) => Text(
    value,
    textAlign: align,
    maxLines: lines,
    overflow: lines == null ? null : TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: 'NotoSansKR',
      fontSize: size,
      fontWeight: weight,
      color: color,
    ),
  );

  Widget _svg(String name, double size, {Color? color}) => SvgPicture.asset(
    '$_webIcons/web_$name.svg',
    width: size,
    height: size,
    colorFilter: color == null
        ? null
        : ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );

  Widget _box(
    Widget child, {
    Color color = Colors.white,
    Color border = _line,
    double radius = 3,
    EdgeInsetsGeometry? padding,
    double? width,
    double? height,
  }) => Container(
    width: width,
    height: height,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(radius),
    ),
    child: child,
  );

  /// `버튼 · …` (white, 3px radius) and `웹v2 / 버튼`.
  Widget _button(
    String label,
    VoidCallback? onPressed, {
    double? width,
    double height = 30,
    double size = 13,
    Color color = Colors.white,
    Color text = _ink,
    Color border = _line,
    double radius = 3,
    FontWeight weight = FontWeight.w700,
    Widget? icon,
    Key? key,
  }) => SizedBox(
    width: width,
    height: height,
    child: OutlinedButton(
      key: key,
      style: OutlinedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: text,
        disabledForegroundColor: text.withValues(alpha: 0.45),
        disabledBackgroundColor: color.withValues(alpha: 0.6),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: Size(0, height),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        textStyle: TextStyle(
          fontFamily: 'NotoSansKR',
          fontSize: size,
          fontWeight: weight,
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon, const SizedBox(width: 6)],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    ),
  );

  Widget _badge(
    String key, {
    double width = 74,
    String? label,
    FontWeight weight = FontWeight.w500,
  }) {
    final s = _status[key]!;
    return Container(
      width: width,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: s.$1,
        borderRadius: BorderRadius.circular(12),
      ),
      child: _t(label ?? s.$3, 14, weight: weight, color: s.$2, lines: 1),
    );
  }

  /// `웹v2 / 상태 배지` with a leading dot.
  Widget _dotBadge(String label, Color bg, Color fg, String dot) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _svg(dot, 7),
        const SizedBox(width: 6),
        _t(label, 14, weight: FontWeight.w500, color: fg),
      ],
    ),
  );

  void _openDetail(CareCase c) => setState(() {
    selectedCaseId = c.id;
    webPage = 'detail';
  });

  List<CareCase> get _visibleCases => store.cases
      .where(
        (c) =>
            searchQuery.isEmpty ||
            c.name.contains(searchQuery) ||
            c.id.contains(searchQuery) ||
            c.displayNo.toLowerCase().contains(searchQuery.toLowerCase()),
      )
      .toList();

  // ---------------------------------------------------------------- shell

  /// Narrowest page the clinician web lays out for; narrower windows scroll
  /// sideways. Pages below adapt between this and the 1440px Figma frame.
  static const _minPageWidth = 1100.0;

  Widget _web(BuildContext context) {
    if (store.loading) return const Center(child: CircularProgressIndicator());
    if (store.error != null && store.cases.isEmpty) {
      return ConnectionNotice(store: store);
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: box.maxWidth < _minPageWidth ? _minPageWidth : box.maxWidth,
          child: Column(
            children: [
              _header(compact: box.maxWidth < 1440),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sidebar(context),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (store.error != null) ...[
                              _t(store.error!, 14, color: _red),
                              const SizedBox(height: 12),
                            ],
                            if (webPage == 'home')
                              _home()
                            else if (webPage == 'rooms')
                              _rooms()
                            else if (webPage == 'list')
                              _list()
                            else if (webPage == 'schedule')
                              _schedule()
                            else if (webPage == 'approval')
                              _approval()
                            else ...[
                              _t(
                                '환자 상세',
                                24,
                                weight: FontWeight.w700,
                                color: _ink,
                              ),
                              const SizedBox(height: 16),
                              _finalDetail(context),
                            ],
                            if (store.cases.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: _t('조회 가능한 담당 환자가 없습니다.', 14),
                              ),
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

  /// `Web / 공통 헤더` (1323:10014).
  /// [compact]: page narrower than the 1440px Figma frame. The brand area
  /// matches the sidebar width and the long refresh time is left to the pages.
  Widget _header({bool compact = false}) {
    final updated = store.cases.isEmpty
        ? DateTime.now()
        : store.cases.first.updatedAt;
    final unread = store.alerts.any(store.isAlertUnread);
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(28, 0, 30, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _frame),
      ),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 224 : 330,
            child: Row(
              children: [
                _svg('brand', 28),
                const SizedBox(width: 12),
                _t('곁', 20, weight: FontWeight.w700),
                const SizedBox(width: 12),
                _t('의료진 웹', 14, weight: FontWeight.w500),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 31, right: 12),
                child: SizedBox(
                  width: 350,
                  height: 40,
                  child: TextField(
                    onChanged: (value) =>
                        setState(() => searchQuery = value.trim()),
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(fontSize: 14, color: _ink),
                    decoration: InputDecoration(
                      hintText: '담당 환자 이름 또는 번호 검색',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Color(0xff6b7785),
                      ),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 11, right: 8),
                        child: _svg('search', 18),
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 37),
                      filled: true,
                      fillColor: const Color(0xfff3f6f8),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: _line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: const BorderSide(color: _blue),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          Tooltip(
            message: unread ? '새 알림 있음' : '알림',
            child: Semantics(
              button: true,
              label: unread ? '새 알림 있음' : '알림',
              child: InkWell(
                onTap: () => setState(() => webPage = 'home'),
                child: _box(
                  Stack(
                    children: [
                      Positioned(left: 7, top: 7, child: _svg('bell', 22)),
                      if (unread)
                        Positioned(
                          left: 26,
                          top: 4,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                  width: 38,
                  height: 38,
                  radius: 4,
                  border: Colors.transparent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 27),
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            color: const Color(0xfff3f3f3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _svg('dot', 8),
                const SizedBox(width: 7),
                _t(
                  store.localPreview
                      ? '가상 시연'
                      : store.connected
                      ? '연결됨'
                      : '연결 확인 필요',
                  12,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.all(8),
            child: _t(
              store.localPreview ? '가상의료진 · 시연' : '${store.name ?? ''} · 의료진',
              14,
              weight: FontWeight.w700,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            _t('마지막 갱신 ${_korClock(updated)}', 15),
          ],
          const SizedBox(width: 12),
          SizedBox(
            width: 82,
            height: 30,
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xff02b8fe),
                foregroundColor: Colors.black,
                padding: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(
                  side: BorderSide(color: _frame),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'NotoSansKR',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: store.refresh,
              child: const Text('새로고침'),
            ),
          ),
          if (!store.localPreview) ...[
            const SizedBox(width: 8),
            TextButton(onPressed: store.logout, child: const Text('로그아웃')),
          ],
        ],
      ),
    );
  }

  /// `사이드바` with `메뉴 · …` items (176×38).
  Widget _sidebar(BuildContext context) {
    const menu = {
      'home': ('홈', 'home'),
      'rooms': ('수술실 현황', 'rooms'),
      'list': ('담당 환자', 'patients'),
      'schedule': ('수술 일정', 'schedule'),
      'approval': ('문구 승인', 'approval'),
    };
    return Container(
      width: 224,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: _frame)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 20,
              child: _t(
                '업무 메뉴',
                12,
                weight: FontWeight.w700,
                color: const Color(0xff4b5563),
              ),
            ),
            for (final e in menu.entries) ...[
              const SizedBox(height: 10),
              Builder(
                builder: (context) {
                  final selected =
                      webPage == e.key ||
                      e.key == 'list' && webPage == 'detail';
                  return SizedBox(
                    height: 38,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 10, right: 8),
                        backgroundColor: selected
                            ? const Color(0xffe6f2fc)
                            : Colors.white,
                        foregroundColor: selected ? _blue : _slate,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'NotoSansKR',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => setState(() => webPage = e.key),
                      child: Row(
                        children: [
                          _svg(e.value.$2, 20, color: selected ? _blue : _sub),
                          const SizedBox(width: 8),
                          Expanded(child: Text(e.value.$1)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 20),
            const Divider(color: _line, height: 1),
            const SizedBox(height: 12),
            _t('담당 환자와 허용된 정보만 표시됩니다.', 12, color: _sub),
            const SizedBox(height: 8),
            if (store.previewRoleSwitch)
              TextButton(
                onPressed: () => _patientPreview(context),
                child: const Text('환자 앱 미리보기'),
              ),
            for (final c in store.cases.where(store.canRestartDemo))
              TextButton(
                onPressed: store.busy ? null : () => _restartDemo(c),
                child: const Text('시연 처음부터 시작'),
              ),
          ],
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

  // ----------------------------------------------------------------- home

  /// `W01 · 홈 / 오늘의 업무` (1312:10014).
  Widget _home() {
    final cases = _visibleCases;
    final urgent = cases.where(_delayed).length;
    final today = DateTime.now();
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    final k = _kst(today);
    Widget summary(String label, String value) => Expanded(
      child: _box(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
          child: Column(
            children: [
              _t(
                label,
                14,
                weight: FontWeight.w700,
                color: _sub,
                align: TextAlign.center,
              ),
              const SizedBox(height: 4),
              _t(
                value,
                28,
                weight: FontWeight.w700,
                color: const Color(0xff00a6e8),
                align: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 38,
          child: Row(
            children: [
              _t('오늘의 업무', 24, weight: FontWeight.w700, color: _ink),
              const Spacer(),
              _t(
                '${k.year}년 ${k.month}월 ${k.day}일 ${days[k.weekday - 1]}요일',
                14,
                weight: FontWeight.w500,
                color: _sub,
              ),
            ],
          ),
        ),
        const SizedBox(height: 0),
        // `변경 사항 알림` with the 4px `긴급 표시` bar.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: _red),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.fromLTRB(15, 8, 40, 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: _line),
                      right: BorderSide(color: _line),
                      bottom: BorderSide(color: _line),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 84,
                        child: _t(
                          '긴급 $urgent건',
                          14,
                          weight: FontWeight.w700,
                          color: _red,
                        ),
                      ),
                      _t(
                        '변경 사항 ${store.alerts.length}건',
                        15,
                        weight: FontWeight.w700,
                        color: _slate,
                      ),
                      const Spacer(),
                      _button(
                        '상세 보기',
                        () => setState(() => webPage = 'list'),
                        width: 108,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              summary('오늘 수술', '${cases.length}건'),
              const SizedBox(width: 16),
              summary('담당 환자', '${cases.length}명'),
              const SizedBox(width: 16),
              summary(
                '처방·수액 확인',
                '${cases.where((c) => c.guidance['medication'] != null || c.guidance['infusion'] != null).length}건',
              ),
              const SizedBox(width: 16),
              summary('문구 승인 대기', '0건'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _homeTable(cases),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _homeTasks(cases)),
              const SizedBox(width: 16),
              Expanded(
                child: _panel(
                  '승인할 문구',
                  _button(
                    '문구 승인으로 이동',
                    () => setState(() => webPage = 'approval'),
                    width: 148,
                  ),
                  [
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: _t('연결된 승인 요청이 없습니다.', 14, color: _sub),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _panel(String title, Widget action, List<Widget> children) => _box(
    Padding(
      padding: const EdgeInsets.fromLTRB(17, 10, 19, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _t(title, 18, weight: FontWeight.w700, color: _ink),
              ),
              action,
            ],
          ),
          ...children,
        ],
      ),
    ),
  );

  /// `오늘 수술 현황 표` (`내 오늘 일정`).
  Widget _homeTable(List<CareCase> cases) {
    // Figma widths act as proportions so the table also fits narrower pages.
    Widget head(String label, double width) {
      final text = _t(label, 12, weight: FontWeight.w700, color: _sub);
      return label == '관리'
          ? SizedBox(width: width, child: text)
          : Expanded(flex: width.round(), child: text);
    }

    return _box(
      Padding(
        padding: const EdgeInsets.fromLTRB(15, 9, 15, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 2),
                Expanded(
                  child: _t(
                    '내 오늘 일정',
                    18,
                    weight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                _button(
                  '수술 일정 전체 보기',
                  () => setState(() => webPage = 'schedule'),
                  width: 204,
                  height: 32,
                ),
                const SizedBox(width: 4),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              height: 30,
              color: const Color(0xfff3f6f8),
              padding: const EdgeInsets.only(left: 8),
              child: Row(
                children: [
                  head('환자', 288),
                  head('수술실', 112),
                  head('시간', 256),
                  head('상태', 160),
                  head('관리', 120),
                ],
              ),
            ),
            for (final c in cases.take(7)) _homeRow(c),
            if (cases.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: _t('조회 가능한 담당 환자가 없습니다.', 14, color: _sub),
              ),
          ],
        ),
      ),
    );
  }

  Widget _homeRow(CareCase c) {
    final key = _statusKey(c);
    final delay = key == 'delay';
    final inSurgery = c.stage.index >= CareStage.surgery.index;
    final time = inSurgery
        ? c.surgeryMin == null
              ? '예상시간 재산정 중'
              : '종료 ${_korRange(c.surgeryMin, c.surgeryMax)}'
        : '입실 ${_korRange(c.expectedMin, c.expectedMax)}';
    final sub = delay
        ? c.message
        : inSurgery
        ? stageMessage(c.stage)
        : null;
    final action = delay
        ? '지연 안내'
        : key == 'wait'
        ? '단계 변경'
        : '상세';
    return Container(
      color: delay ? const Color(0xfffff8f7) : null,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.only(left: 8, top: 4, bottom: 4),
      decoration: delay
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: _line)),
            ),
      child: Row(
        children: [
          Expanded(
            flex: 288,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _t(c.name, 15, weight: FontWeight.w600, color: _ink),
                _t(
                  [
                    c.displayNo,
                    if (c.sex != null && c.age != null) '${c.sex}/${c.age}',
                  ].join(' · '),
                  12,
                  color: _sub,
                ),
              ],
            ),
          ),
          Expanded(
            flex: 112,
            child: _t(
              c.roomNumber == null ? '확인 중' : '${c.roomNumber}번방',
              14,
              weight: FontWeight.w500,
              color: _ink,
            ),
          ),
          Expanded(
            flex: 256,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _t(
                  time,
                  14,
                  weight: FontWeight.w500,
                  color: delay ? _red : _ink,
                ),
                if (sub != null)
                  _t(
                    sub,
                    delay ? 12 : 11,
                    color: delay ? _red : _sub,
                    lines: 1,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 160,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _badge(
                key,
                weight: delay ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _button(
                action,
                () => _openDetail(c),
                width: 96,
                height: 32,
                text: delay ? _red : _ink,
                border: delay ? const Color(0xffe5b8b5) : _line,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// `담당 환자 업무`.
  Widget _homeTasks(List<CareCase> cases) {
    final rows = <(String, String, String)>[
      for (final c in cases.take(4)) ...[
        if (c.guidance['medication'] != null)
          ('${c.name} · 처방', c.guidance['medication']!, 'info'),
        if (c.guidance['infusion'] != null)
          ('${c.name} · 수액', c.guidance['infusion']!, 'info'),
        if (c.roundsMin != null)
          (
            '${c.name} · 회진',
            '${_korRange(c.roundsMin, c.roundsMax)} 예정',
            'wait',
          ),
      ],
    ];
    return _panel(
      '담당 환자 업무',
      _button('담당 환자 보기', () => setState(() => webPage = 'list'), width: 138),
      [
        const SizedBox(height: 8),
        for (var i = 0; i < rows.length && i < 4; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: i == 0
                ? null
                : const BoxDecoration(
                    border: Border(top: BorderSide(color: _line)),
                  ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _t(
                        rows[i].$1,
                        14,
                        weight: FontWeight.w700,
                        color: _ink,
                        lines: 1,
                      ),
                      const SizedBox(height: 2),
                      _t(rows[i].$2, 12, color: _sub, lines: 1),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _badge(
                  rows[i].$3,
                  width: 98,
                  label: rows[i].$3 == 'wait' ? '대기' : null,
                ),
                const SizedBox(width: 18),
              ],
            ),
          ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _t('확인된 처방·수액·회진 업무가 없습니다.', 14, color: _sub),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- rooms

  /// `Web / Metric Card` (W02).
  Widget _metric(String label, int count, String note) => Expanded(
    child: _box(
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _t(label, 15, align: TextAlign.center),
            const SizedBox(height: 2),
            _t(
              '$count건',
              23,
              weight: FontWeight.w700,
              color: const Color(0xff02b8fe),
              align: TextAlign.center,
            ),
            const SizedBox(height: 2),
            _t(note, 15, align: TextAlign.center),
          ],
        ),
      ),
      border: _frame,
      radius: 0,
    ),
  );

  Widget _filterBox(String label, {double? width}) => Container(
    width: width,
    height: 30,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(border: Border.all(color: _frame)),
    child: _t(label, 14, weight: FontWeight.w500, lines: 1),
  );

  Widget _pageTitle(String title, {List<Widget> actions = const []}) =>
      SizedBox(
        height: 48,
        child: Row(
          children: [
            Expanded(child: _t(title, 28, weight: FontWeight.w700, lines: 1)),
            ...actions,
          ],
        ),
      );

  /// `W02 · 수술실 현황` (1255:13370).
  Widget _rooms() {
    final cases = store.cases;
    final base = cases.isEmpty ? DateTime.now() : cases.first.expectedMin;
    Widget legend(String label, String key, double width) => Container(
      width: width,
      height: 30,
      alignment: Alignment.center,
      color: _status[key]!.$1,
      child: _t(label, 14, weight: FontWeight.w500, color: _status[key]!.$2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pageTitle(
          '수술실 현황',
          actions: [
            _filterBox(_ymd(base)),
            const SizedBox(width: 10),
            _filterBox('전체 구역', width: 90),
          ],
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _metric('오늘 예정', cases.length, '선택 날짜 기준'),
              const SizedBox(width: 16),
              _metric(
                '수술 중',
                cases.where((c) => c.stage == CareStage.surgery).length,
                '현재 진행 중',
              ),
              const SizedBox(width: 16),
              _metric(
                '수술 대기',
                cases
                    .where((c) => c.stage.index < CareStage.surgery.index)
                    .length,
                '예정 입실 대기',
              ),
              const SizedBox(width: 16),
              _metric(
                '수술 종료',
                cases
                    .where((c) => c.stage.index > CareStage.surgery.index)
                    .length,
                '회복·복귀 포함',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 38,
          child: Row(
            children: [
              _t('상태 범례', 14, weight: FontWeight.w500),
              const SizedBox(width: 10),
              legend('수술 중', 'progress', 84),
              const SizedBox(width: 10),
              legend('수술 대기', 'wait', 84),
              const SizedBox(width: 10),
              legend('수술 종료', 'done', 92),
              const SizedBox(width: 10),
              Container(
                width: 86,
                height: 30,
                decoration: BoxDecoration(border: Border.all(color: _frame)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _svg('cleaning_legend', 8),
                    const SizedBox(width: 6),
                    _t('소독중', 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (var area = 0; area < 3; area++) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              _t('${['A', 'B', 'C'][area]}구역', 20, weight: FontWeight.w700),
              const SizedBox(width: 8),
              _t(
                '수술방 ${[for (var i = 1; i <= 4; i++) area * 4 + i].join(' · ')}',
                12,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 1; i <= 4; i++) ...[
                if (i > 1) const SizedBox(width: 16),
                Expanded(child: _room(area * 4 + i)),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _room(int number) {
    final room = store.rooms.where((r) => r['number'] == number).firstOrNull;
    final closed = room?['is_open'] == false;
    final cleaning = room?['is_cleaning'] == true;
    final patients = store.casesInRoom(number);
    return Container(
      key: ValueKey('operating-room-$number'),
      constraints: const BoxConstraints(minHeight: 154),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border.all(color: _frame)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 24,
            child: Row(
              children: [
                if (cleaning) ...[
                  Semantics(label: '소독중', child: _svg('cleaning', 9)),
                  const SizedBox(width: 8),
                ],
                _t('$number번 수술방', 14, weight: FontWeight.w500),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (room == null)
            SizedBox(height: 78, child: Center(child: _t('운영 정보 확인 중', 12)))
          else if (closed)
            Container(
              height: 92,
              alignment: Alignment.center,
              color: const Color(0xffe8f2fa),
              child: _t('미개설', 14, weight: FontWeight.w500),
            )
          else if (patients.isEmpty)
            SizedBox(height: 78, child: Center(child: _t('오늘 일정 없음', 12)))
          else
            for (final c in patients) ...[
              InkWell(
                key: ValueKey('room-case-${c.id}'),
                onTap: () => _openDetail(c),
                child: Container(
                  margin: const EdgeInsets.only(right: 4, bottom: 8),
                  constraints: const BoxConstraints(minHeight: 30),
                  padding: const EdgeInsets.all(6),
                  color: _status[_roomStatus(c)]!.$1,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.roomSummary(position: store.roomPosition(c)),
                          semanticsLabel:
                              '${c.roomSummary(position: store.roomPosition(c))}, ${stageMessage(c.stage)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }

  String _roomStatus(CareCase c) => c.stage == CareStage.surgery
      ? 'progress'
      : c.stage.index > CareStage.surgery.index
      ? 'done'
      : 'wait';

  void _changeRoom(CareCase c) {
    if (!c.stage.canChangeRoom) return;
    showDialog<void>(
      context: context,
      builder: (_) => RoomChangeDialog(store: store, careCase: c),
    );
  }

  // ----------------------------------------------------------------- list

  static const _inpatientStages = {
    CareStage.ward,
    CareStage.inpatient,
    CareStage.discharged,
  };

  /// `W03 · 수술 환자 목록` (1255:13502).
  Widget _list() {
    final inpatients = store.cases
        .where((c) => _inpatientStages.contains(c.stage))
        .length;
    final rows = _visibleCases
        .where(
          (c) => patientView != '입원 중' || _inpatientStages.contains(c.stage),
        )
        .toList();
    final updated = store.cases.isEmpty
        ? DateTime.now()
        : store.cases.first.updatedAt;
    Widget view(String label, String text) {
      final selected = patientView == label;
      return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: () => setState(() => patientView = label),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            width: 122,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? _tint : Colors.white,
              border: selected || label != '전체'
                  ? null
                  : Border.all(color: _line),
              borderRadius: BorderRadius.circular(4),
            ),
            child: _t(
              text,
              14,
              weight: FontWeight.w500,
              color: selected ? _brand : Colors.black,
            ),
          ),
        ),
      );
    }

    (String, Color) status(CareCase c) => switch (c.stage) {
      CareStage.preparing => ('예정', Colors.black),
      CareStage.surgery => ('진행 중', _status['progress']!.$2),
      _ when c.stage.index < CareStage.surgery.index => (
        '수술 대기',
        _status['wait']!.$2,
      ),
      _ => ('수술 종료', _status['done']!.$2),
    };
    Widget cell(
      double width,
      List<String> lines, {
      double size = 12,
      Color? color,
      FontWeight weight = FontWeight.w400,
    }) => SizedBox(
      width: width,
      child: Text(
        lines.join('\n'),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: size,
          height: size == 14 ? 22 / 14 : 20 / 12,
          color: color ?? Colors.black,
          fontWeight: weight,
        ),
      ),
    );
    const baseWidths = [
      138.0,
      92.0,
      150.0,
      112.0,
      128.0,
      120.0,
      180.0,
      115.0,
      110.0,
    ];
    // Fit the table to the panel when possible so the last column (수술방
    // 변경) is not clipped on common laptop widths (about 1080px and wider):
    // text columns shrink at most to 55% and wrap, rows grow to fit. When even
    // that does not fit (narrower window / large text) the table scrolls
    // horizontally with a visible scrollbar.
    const tableOverhead = 12.0 * 2 + 12.0 * 8;
    List<double> fitWidths(double available) {
      final fixed = baseWidths.last;
      final flexible = baseWidths
          .take(baseWidths.length - 1)
          .fold(0.0, (a, b) => a + b);
      final scale = ((available - tableOverhead - fixed) / flexible).clamp(
        0.55,
        1.6,
      );
      return [
        for (final w in baseWidths.take(baseWidths.length - 1)) w * scale,
        fixed,
      ];
    }

    const heads = [
      '환자',
      '수술 상태',
      '수술명·일자',
      '담당 의료진',
      '수술실·시간',
      '입원',
      '처방·수액',
      '회진·면담',
      '수술방 변경',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _pageTitle(
          '수술 환자 목록',
          actions: [
            _filterBox(
              _ymd(
                store.cases.isEmpty
                    ? DateTime.now()
                    : store.cases.first.expectedMin,
              ),
              width: 132,
            ),
            const SizedBox(width: 10),
            _filterBox('담당 환자', width: 132),
            const SizedBox(width: 24),
            SizedBox(
              height: 36,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _brand,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'NotoSansKR',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: store.cases.isEmpty
                    ? null
                    : () => _openDetail(
                        store.cases.firstWhere(
                          (c) => c.id == selectedCaseId,
                          orElse: () => store.cases.first,
                        ),
                      ),
                child: const Text('일정·시간 변경'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 46,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                decoration: BoxDecoration(border: Border.all(color: _frame)),
                child: Row(
                  children: [
                    view('오늘 수술', '오늘 수술 ${store.cases.length}'),
                    const SizedBox(width: 4),
                    view('입원 중', '입원 중 $inpatients'),
                    const SizedBox(width: 4),
                    view('전체', '전체 ${store.cases.length}'),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 360,
                height: 30,
                child: TextField(
                  onChanged: (value) =>
                      setState(() => searchQuery = value.trim()),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: '환자명 또는 가상 환자번호 검색',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 6),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: _frame),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: _blue),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 42,
          child: Row(
            children: [
              _filterBox('전체 수술방', width: 138),
              const SizedBox(width: 10),
              _filterBox('전체 상태', width: 130),
              const SizedBox(width: 10),
              _filterBox('전체 진료과', width: 132),
              const SizedBox(width: 10),
              _filterBox('전체 담당의', width: 148),
              const SizedBox(width: 10),
              _button(
                '필터 초기화',
                () => setState(() => patientView = '오늘 수술'),
                width: 108,
                radius: 4,
                text: _ink2,
                weight: FontWeight.w500,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _t(
                  '총 ${rows.length}명 · 마지막 갱신 ${_korClock(updated)}',
                  12,
                  align: TextAlign.right,
                ),
              ),
              const SizedBox(width: 10),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(border: Border.all(color: _frame)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final widths = fitWidths(box.maxWidth);
                  return Scrollbar(
                    controller: tableScroll,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: tableScroll,
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 12,
                        horizontalMargin: 12,
                        headingRowHeight: 48,
                        dataRowMinHeight: 68,
                        dataRowMaxHeight: double.infinity,
                        dividerThickness: 1,
                        showCheckboxColumn: false,
                        headingRowColor: const WidgetStatePropertyAll(
                          Colors.white,
                        ),
                        columns: [
                          for (var i = 0; i < heads.length; i++)
                            DataColumn(
                              headingRowAlignment: MainAxisAlignment.center,
                              label: SizedBox(
                                width: widths[i],
                                child: _t(
                                  heads[i],
                                  12,
                                  align: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                        rows: [
                          for (final c in rows)
                            DataRow(
                              color: WidgetStatePropertyAll(
                                c.id == selectedCaseId ? _tint : Colors.white,
                              ),
                              onSelectChanged: (_) => _openDetail(c),
                              cells: [
                                DataCell(
                                  cell(
                                    widths[0],
                                    [
                                      c.name,
                                      [
                                        c.displayNo,
                                        if (c.sex != null && c.age != null)
                                          '${c.sex}/${c.age}',
                                      ].join(' · '),
                                    ],
                                    size: 14,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                                DataCell(
                                  cell(
                                    widths[1],
                                    [status(c).$1],
                                    size: 14,
                                    weight: FontWeight.w500,
                                    color: status(c).$2,
                                  ),
                                ),
                                DataCell(
                                  cell(widths[2], [
                                    '수술명 확인 중',
                                    _ymd(c.expectedMin),
                                  ]),
                                ),
                                DataCell(
                                  cell(widths[3], [
                                    c.departmentCode ?? '진료과 확인 중',
                                    c.surgeonName ?? '담당 의료진 확인 중',
                                  ]),
                                ),
                                DataCell(
                                  cell(widths[4], [
                                    c.roomLabel,
                                    _korRange(c.expectedMin, c.expectedMax),
                                  ]),
                                ),
                                DataCell(
                                  cell(widths[5], [
                                    _inpatientStages.contains(c.stage)
                                        ? '입원 중'
                                        : '입원 예정',
                                    '기간 확인 중',
                                  ]),
                                ),
                                DataCell(
                                  cell(widths[6], [
                                    c.guidance['medication'] ?? '처방 확인 중',
                                    c.guidance['infusion'] ?? '수액 확인 중',
                                  ]),
                                ),
                                DataCell(
                                  cell(widths[7], [
                                    '회진',
                                    c.roundsMin == null
                                        ? '회진 시간 재확인 중'
                                        : _korRange(c.roundsMin, c.roundsMax),
                                  ]),
                                ),
                                DataCell(
                                  Center(
                                    child: _button(
                                      '수술방 변경',
                                      store.busy || !c.stage.canChangeRoom
                                          ? null
                                          : () => _changeRoom(c),
                                      key: ValueKey('change-room-${c.id}'),
                                      width: widths[8],
                                      height: 32,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Container(
                height: 54,
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: _frame)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ExcludeSemantics(
                      child: _t('<', 20, weight: FontWeight.w500, color: _sub),
                    ),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        children: const [
                          TextSpan(
                            text: '1',
                            style: TextStyle(color: Color(0xff02b8fe)),
                          ),
                          TextSpan(text: ' / 1'),
                        ],
                      ),
                    ),
                    ExcludeSemantics(
                      child: _t('>', 20, weight: FontWeight.w500, color: _sub),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _t('행을 선택하면 환자 상세 패널이 열립니다.', 12),
      ],
    );
  }

  // ------------------------------------------------------------- schedule

  static const _blockColors = {
    'progress': Color(0xffe8f0e9),
    'wait': Color(0xfffff2d9),
    'delay': Color(0xfffff1f0),
    'done': Color(0xfffae8d6),
    'info': Color(0xffeaf3fc),
  };

  /// `W05 · 수술 일정 (주간)` (1279:10073).
  Widget _schedule() {
    final now = DateTime.now();
    final nowK = _kst(now);
    final base = store.localPreview && store.cases.isNotEmpty
        ? _kst(store.cases.first.expectedMin)
        : nowK;
    final start = DateTime(base.year, base.month, base.day)
        .subtract(Duration(days: base.weekday % 7))
        .add(Duration(days: weekOffset * 7));
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];
    bool sameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    final todayIndex = days.indexWhere((d) => sameDay(d, nowK));
    final focus = todayIndex < 0 ? 3 : todayIndex;
    final week = [
      for (final c in store.cases)
        if (days.any((d) => sameDay(d, _kst(c.expectedMin)))) c,
    ];
    var firstHour = 8, lastHour = 20;
    for (final c in week) {
      final s = _kst(c.expectedMin);
      firstHour = s.hour < firstHour ? s.hour : firstHour;
      lastHour = s.hour + 2 > lastHour ? (s.hour + 2).clamp(0, 24) : lastHour;
    }
    const hourHeight = 54.0;
    final gridHeight = (lastHour - firstHour) * hourHeight;
    double y(DateTime k) =>
        ((k.hour - firstHour) * 60 + k.minute) / 60 * hourHeight;
    final delayed = store.cases.where(_delayed).toList();
    final checking = store.cases
        .where((c) => c.stage == CareStage.surgery && c.surgeryMin == null)
        .toList();
    Widget navButton(String icon, String label, VoidCallback onTap) =>
        Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xffc9d2de)),
              ),
              child: _svg(icon, 18),
            ),
          ),
        );
    Widget legend(String label, String key, double width) => Container(
      width: width,
      height: 22,
      alignment: Alignment.center,
      color: _blockColors[key],
      child: _t(label, 14, weight: FontWeight.w500, color: _status[key]!.$2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _t('수술 일정', 24, weight: FontWeight.w700, color: _ink2),
                    _t(
                      '이번 주 담당 수술 ${week.length}건 · 시간은 입실 예상 기준',
                      14,
                      color: _ink2,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                color: const Color(0xfff0f3f7),
                child: Row(
                  children: [
                    for (final label in ['일', '주', '월'])
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: label == '주'
                            ? const BoxDecoration(
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x1417212b),
                                    offset: Offset(0, 1),
                                    blurRadius: 3,
                                  ),
                                ],
                              )
                            : null,
                        child: Semantics(
                          selected: label == '주',
                          child: _t(
                            label,
                            14,
                            weight: label == '주'
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: label == '주'
                                ? _ink2
                                : _ink2.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 38,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _brand,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'NotoSansKR',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onPressed: store.cases.isEmpty
                      ? null
                      : () => _openDetail(
                          store.cases.firstWhere(
                            (c) => c.id == selectedCaseId,
                            orElse: () => store.cases.first,
                          ),
                        ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _svg('plus', 18),
                      const SizedBox(width: 6),
                      const Text('일정·시간 변경'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 37,
          child: Row(
            children: [
              navButton(
                'chev_left',
                '이전 주',
                () => setState(() => weekOffset--),
              ),
              const SizedBox(width: 8),
              _t(
                '${days.first.year}년 ${days.first.month}월 ${days.first.day}일 – ${days.last.month}월 ${days.last.day}일',
                18,
                weight: FontWeight.w700,
                color: _ink2,
              ),
              const SizedBox(width: 8),
              navButton(
                'chev_right',
                '다음 주',
                () => setState(() => weekOffset++),
              ),
              const SizedBox(width: 12),
              _button(
                '오늘',
                () => setState(() => weekOffset = 0),
                height: 37,
                size: 14,
                radius: 8,
                weight: FontWeight.w500,
                text: _ink2,
                border: const Color(0xffc9d2de),
              ),
              const Spacer(),
              legend('수술 중', 'progress', 78),
              const SizedBox(width: 8),
              legend('수술 대기', 'wait', 84),
              const SizedBox(width: 8),
              legend('지연', 'delay', 60),
              const SizedBox(width: 8),
              legend('수술 종료', 'done', 78),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _box(
                Column(
                  children: [
                    SizedBox(
                      height: 52,
                      child: Row(
                        children: [
                          const SizedBox(width: 48),
                          for (var i = 0; i < 7; i++)
                            Expanded(
                              flex: i == focus ? 250 : 84,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _t(
                                    ['일', '월', '화', '수', '목', '금', '토'][i],
                                    12,
                                    weight: FontWeight.w500,
                                    color: _ink2,
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 1,
                                    ),
                                    color: i == todayIndex ? _brand : null,
                                    child: _t(
                                      '${days[i].day}',
                                      15,
                                      weight: FontWeight.w700,
                                      color: i == todayIndex
                                          ? Colors.white
                                          : _ink2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: gridHeight,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final columnWidth =
                              (box.maxWidth - 48) / (6 * 84 + 250);
                          double left(int i) {
                            var x = 48.0;
                            for (var j = 0; j < i; j++) {
                              x += (j == focus ? 250 : 84) * columnWidth;
                            }
                            return x;
                          }

                          double width(int i) =>
                              (i == focus ? 250 : 84) * columnWidth;
                          final blocks = <Widget>[];
                          for (var i = 0; i < 7; i++) {
                            final dayCases =
                                week
                                    .where(
                                      (c) =>
                                          sameDay(days[i], _kst(c.expectedMin)),
                                    )
                                    .toList()
                                  ..sort(
                                    (a, b) =>
                                        a.expectedMin.compareTo(b.expectedMin),
                                  );
                            for (var n = 0; n < dayCases.length; n++) {
                              final c = dayCases[n];
                              final key = _statusKey(c);
                              final wide = i == focus;
                              final half = (width(i) - 9) / 2;
                              final lane = wide ? n % 2 : 0;
                              blocks.add(
                                Positioned(
                                  left: left(i) + 3 + lane * (half + 3),
                                  top: y(_kst(c.expectedMin)),
                                  width: wide ? half : width(i) - 7,
                                  height: 58,
                                  child: Semantics(
                                    button: true,
                                    label: '${c.name}, ${_status[key]!.$3}',
                                    child: InkWell(
                                      onTap: () => _openDetail(c),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: _blockColors[key],
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border(
                                            left: BorderSide(
                                              color: _status[key]!.$2,
                                              width: 3,
                                            ),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        child: ExcludeSemantics(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                _t(
                                                  c.name,
                                                  13,
                                                  weight: FontWeight.w700,
                                                  color: _ink2,
                                                  lines: 1,
                                                  align: TextAlign.center,
                                                ),
                                                _t(
                                                  wide
                                                      ? '${_korClock(c.expectedMin)}\n${c.roomNumber == null ? '방 확인 중' : '${c.roomNumber}번방'}'
                                                      : _korClock(
                                                          c.expectedMin,
                                                        ),
                                                  12,
                                                  color: _ink2,
                                                  lines: wide ? 2 : 1,
                                                  align: TextAlign.center,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }
                          }
                          final showNow =
                              todayIndex >= 0 &&
                              nowK.hour >= firstHour &&
                              nowK.hour < lastHour;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (todayIndex >= 0)
                                Positioned(
                                  left: left(todayIndex),
                                  width: width(todayIndex),
                                  top: 0,
                                  bottom: 0,
                                  child: const ColoredBox(
                                    color: Color(0xfff3f8fc),
                                  ),
                                ),
                              for (var h = firstHour; h < lastHour; h++) ...[
                                Positioned(
                                  left: 48,
                                  right: 0,
                                  top: (h - firstHour) * hourHeight,
                                  height: 1,
                                  child: const ColoredBox(color: _line),
                                ),
                                Positioned(
                                  left: 0,
                                  top: (h - firstHour) * hourHeight + 2,
                                  child: _t(
                                    '${h < 12 ? '오전' : '오후'} ${h % 12 == 0 ? 12 : h % 12}시',
                                    11,
                                    color: _ink2,
                                  ),
                                ),
                              ],
                              for (var i = 1; i < 7; i++)
                                Positioned(
                                  left: left(i),
                                  top: 0,
                                  bottom: 0,
                                  width: 1,
                                  child: const ColoredBox(color: _line),
                                ),
                              Positioned(
                                left: 48 + 84 * columnWidth,
                                top: 0,
                                bottom: 0,
                                width: 1,
                                child: const ColoredBox(color: _line),
                              ),
                              ...blocks,
                              if (showNow) ...[
                                Positioned(
                                  left: left(todayIndex),
                                  width: width(todayIndex),
                                  top: y(nowK),
                                  height: 2,
                                  child: const ColoredBox(
                                    color: Color(0xffb43b3b),
                                  ),
                                ),
                                Positioned(
                                  left: left(todayIndex) - 46,
                                  top: y(nowK) - 9,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    color: const Color(0xffb43b3b),
                                    child: _t(
                                      _korClock(now),
                                      11,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                radius: 0,
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 280,
              child: Column(
                children: [
                  _miniCalendar(days, nowK),
                  const SizedBox(height: 16),
                  _box(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 16, 6, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                color: _tint,
                                child: _svg('clock', 26),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _t(
                                      _korClock(now),
                                      28,
                                      weight: FontWeight.w700,
                                      color: _ink2,
                                      lines: 1,
                                    ),
                                    _t('현재 시각', 12, color: _ink2),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _t(
                            '현재·임박 일정',
                            15,
                            weight: FontWeight.w700,
                            color: _ink2,
                          ),
                          const SizedBox(height: 10),
                          for (final c in [...delayed, ...checking].take(2))
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: const BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Color(0xffe3e8ef)),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _t(
                                          '${c.name} · ${c.roomNumber == null ? '방 확인 중' : '${c.roomNumber}번방'}',
                                          14,
                                          weight: FontWeight.w500,
                                          color: _ink2,
                                          lines: 1,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _delayed(c)
                                          ? _dotBadge(
                                              '지연',
                                              const Color(0xfffff1f0),
                                              _ink2,
                                              'dot_delay',
                                            )
                                          : _dotBadge(
                                              '확인 중',
                                              const Color(0xffeaf3fc),
                                              _ink2,
                                              'dot_info',
                                            ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  _t(
                                    _delayed(c)
                                        ? '입실 ${_korRange(c.expectedMin, c.expectedMax)}'
                                        : '예상시간 재산정 중',
                                    12,
                                    color: _ink2,
                                  ),
                                ],
                              ),
                            ),
                          if (delayed.isEmpty && checking.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: const BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Color(0xffe3e8ef)),
                                ),
                              ),
                              child: _t(
                                '지연·재산정 중인 일정이 없습니다.',
                                12,
                                color: _ink2,
                              ),
                            ),
                          const SizedBox(height: 12),
                          _button(
                            '지연 안내 작성',
                            store.cases.isEmpty
                                ? null
                                : () => _openDetail(
                                    delayed.isNotEmpty
                                        ? delayed.first
                                        : store.cases.first,
                                  ),
                            height: 38,
                            size: 14,
                            radius: 8,
                            weight: FontWeight.w500,
                            text: _ink2,
                            border: const Color(0xffc9d2de),
                            icon: _svg('bell_btn', 18),
                          ),
                        ],
                      ),
                    ),
                    radius: 0,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// `미니 달력 카드`: selecting a date moves the weekly view to that week.
  Widget _miniCalendar(List<DateTime> week, DateTime nowK) {
    final mid = week[3];
    final first = DateTime(mid.year, mid.month);
    final gridStart = first.subtract(Duration(days: first.weekday % 7));
    final nextMonth = DateTime(mid.year, mid.month + 1);
    final rows = <List<DateTime>>[];
    for (
      var d = gridStart;
      d.isBefore(nextMonth);
      d = d.add(const Duration(days: 7))
    ) {
      rows.add([for (var i = 0; i < 7; i++) d.add(Duration(days: i))]);
    }
    bool same(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    Widget cell(Widget child, {Color? color}) => Container(
      width: 38,
      height: 34,
      alignment: Alignment.center,
      color: color,
      child: child,
    );
    return _box(
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 16, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _t(
                    '${mid.year}년 ${mid.month}월',
                    15,
                    weight: FontWeight.w700,
                    color: _ink2,
                  ),
                ),
                Semantics(
                  button: true,
                  label: '이전 달',
                  child: InkWell(
                    onTap: () => setState(() => weekOffset -= 4),
                    child: _svg('chev_left_sm', 18),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: '다음 달',
                  child: InkWell(
                    onTap: () => setState(() => weekOffset += 4),
                    child: _svg('chev_right_sm', 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final d in ['일', '월', '화', '수', '목', '금', '토'])
                  cell(_t(d, 13, weight: FontWeight.w700, color: _ink2)),
              ],
            ),
            for (final row in rows)
              Container(
                color: row.any((d) => same(d, week.first)) ? _tint : null,
                child: Row(
                  children: [
                    for (final d in row)
                      InkWell(
                        onTap: () => setState(
                          () => weekOffset +=
                              (d.difference(week.first).inDays / 7).floor(),
                        ),
                        child: cell(
                          _t(
                            '${d.day}',
                            13,
                            weight: same(d, nowK)
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: same(d, nowK)
                                ? Colors.white
                                : d.month == mid.month
                                ? _ink2
                                : _ink2.withValues(alpha: 0.4),
                          ),
                          color: same(d, nowK) ? _brand : null,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      radius: 0,
    );
  }

  // ------------------------------------------------------------- approval

  /// `W07 · 문구 승인 대기` (1328:10110). Approval requests are not
  /// connected to app data yet (D28), so the queue stays empty and the
  /// actions stay disabled instead of pretending to approve anything.
  Widget _approval() {
    Widget tab(String label, bool selected) => Container(
      width: 90,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? const Color(0xffe6f2fc) : Colors.white,
        border: Border.all(color: selected ? const Color(0xffb7d9f2) : _line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: _t(
        label,
        13,
        weight: selected ? FontWeight.w700 : FontWeight.w600,
        color: selected ? _blue : _sub,
      ),
    );
    Widget section(String icon, String title, String body, String note) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _svg(icon, 16),
                const SizedBox(width: 6),
                _t(title, 15, weight: FontWeight.w600, color: _ink),
              ],
            ),
            const SizedBox(height: 6),
            _box(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: _t(body, 15, color: _sub),
              ),
            ),
            const SizedBox(height: 4),
            _t(note, 12, color: _sub),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _t('문구 승인', 24, weight: FontWeight.w700, color: _ink),
                    const SizedBox(height: 2),
                    _t(
                      '새 문구는 승인 후 공개되고, 기승인 문구는 선택 즉시 적용됩니다.',
                      14,
                      color: _sub,
                    ),
                  ],
                ),
              ),
              tab('승인 대기 0', true),
              const SizedBox(width: 8),
              tab('승인됨 0', false),
              const SizedBox(width: 8),
              tab('반려 0', false),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 366,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _t('승인 요청 목록', 16, weight: FontWeight.w700, color: _ink),
                  const SizedBox(height: 8),
                  _box(
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: _t('연결된 승인 요청이 없습니다.', 14, color: _sub),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _box(
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _svg('file_check', 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _t(
                                  '기승인 문구 · 간호사가 바로 선택 가능',
                                  15,
                                  weight: FontWeight.w600,
                                  color: _ink,
                                ),
                              ),
                            ],
                          ),
                          for (final line in const [
                            '“일정이 다소 늦어지고 있어요.”',
                            '“예상시간을 다시 확인하고 있어요.”',
                            '“곧 입실 준비를 시작해요.”',
                          ]) ...[
                            const SizedBox(height: 8),
                            _t(line, 13, color: _sub),
                          ],
                          const SizedBox(height: 8),
                          _t('시연용 예시 문구예요.', 12, color: _sub),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _box(
                Padding(
                  padding: const EdgeInsets.all(19),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _t(
                        '선택한 승인 요청 없음',
                        18,
                        weight: FontWeight.w600,
                        color: _ink,
                      ),
                      const SizedBox(height: 4),
                      _t(
                        '승인 요청이 연결되면 의료진 내부 상세와 환자·보호자 공개 문구를 함께 검토합니다.',
                        13,
                        color: _sub,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xfff3f6f8),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                _svg('eye_off', 16),
                                const SizedBox(width: 6),
                                _t(
                                  '내부 상세 · 의료진만 보기',
                                  13,
                                  weight: FontWeight.w700,
                                  color: _sub,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _t('연결된 요청이 없어 표시할 내부 상세가 없습니다.', 14, color: _ink),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      section(
                        'smartphone',
                        '환자 앱 공개 문구',
                        '공개할 문구 없음',
                        '쉬운 말 · 진단·수술명 없음',
                      ),
                      const SizedBox(height: 12),
                      section(
                        'smartphone',
                        '보호자 앱 공개 문구',
                        '공개할 문구 없음',
                        '환자가 ‘일정 변경’ 공유를 허용한 보호자에게만 보여요',
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xfff3f6f8),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _t(
                              '공개 전 점검',
                              13,
                              weight: FontWeight.w700,
                              color: _sub,
                            ),
                            for (final item in const [
                              '진단·수술명 없음',
                              '다른 환자 정보 없음',
                              '내부 사유 미포함',
                              '시간은 범위로 표시',
                            ])
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _svg('check', 16, color: _sub),
                                  const SizedBox(width: 4),
                                  _t(
                                    item,
                                    13,
                                    weight: FontWeight.w500,
                                    color: _sub,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _t(
                              '승인 요청이 연결되지 않아 처리할 수 없어요.',
                              13,
                              color: _sub,
                            ),
                          ),
                          _button(
                            '반려',
                            null,
                            height: 36,
                            size: 14,
                            weight: FontWeight.w500,
                            text: _red,
                            border: _red,
                            icon: _svg('x', 18),
                          ),
                          const SizedBox(width: 10),
                          _button(
                            '수정 요청',
                            null,
                            height: 36,
                            size: 14,
                            weight: FontWeight.w500,
                          ),
                          const SizedBox(width: 10),
                          _button(
                            '승인하고 공개',
                            null,
                            height: 36,
                            size: 14,
                            weight: FontWeight.w500,
                            color: _blue,
                            text: Colors.white,
                            icon: _svg('check_white', 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _finalDetail(BuildContext context) {
    if (store.cases.isEmpty) return const SizedBox();
    return LayoutBuilder(
      builder: (context, size) {
        if (size.maxWidth < 900) return _detail(context);
        final c = store.cases.firstWhere(
          (item) => item.id == selectedCaseId,
          orElse: () => store.cases.first,
        );
        const border = Color(0xffdce4ec);
        const muted = Color(0xff64748b);
        Widget panel(Widget child, {Color color = Colors.white}) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        );
        Widget section(String title, List<Widget> children, {Widget? action}) =>
            panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ?action,
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...children,
                ],
              ),
            );
        Widget item(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 95,
                child: Text(
                  label,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
              Expanded(
                child: Text(value, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        );
        Widget link(String label, VoidCallback? onPressed) => TextButton(
          onPressed: onPressed,
          child: Text(label, style: const TextStyle(fontSize: 12)),
        );
        final canAdvance = store.canAdvance(c.stage, caseId: c.id);
        final doctor = store.editingRole == 'doctor';
        final tabs = ['진행·일정', '수술·입원', '지연·알림', '처방·수액'];
        String? shared(String key) {
          final value = c.guidance[key]?.trim();
          return value == null || value.isEmpty ? null : value;
        }

        final medication = shared('medication');
        final infusion = shared('infusion');
        Widget rxCard(String title, String? value, String empty) =>
            section(title, [
              item('환자 공개 안내', value ?? empty),
              item('안내 상태', value == null ? '등록 전 · 의료진 확인 중' : '환자 앱에 공개 중'),
              item('최근 갱신', clockTime(c.updatedAt)),
            ]);
        List<Widget> rxTab() => [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '처방·수액 안내',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton(
                onPressed: store.busy
                    ? null
                    : () => _edit(context, c, 'guidance'),
                child: const Text('처방·수액 안내 수정'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '환자·보호자 앱에 공개되는 확인된 안내만 표시합니다. '
            '처방 등록을 투여 완료로 표시하지 않으며, 투여 속도·용량은 이 화면에서 바꾸지 않습니다.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: rxCard('복약 안내', medication, '등록된 복약 안내가 없습니다.'),
                ),
                const SizedBox(width: 12),
                Expanded(child: rxCard('수액 안내', infusion, '등록된 수액 안내가 없습니다.')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          section('공개 범위', [
            item('환자 앱', '복약·수액 안내 카드에 위 문구 표시'),
            item('보호자 앱', '환자가 허용한 경우에만 표시 · 기본 비공개'),
            item('의료진 내부', '내부 메모는 환자·보호자에게 공개하지 않음'),
          ]),
        ];
        final caseAlerts = store.alerts
            .where((a) => a['case_id'] == c.id)
            .take(5)
            .toList();
        VoidCallback? openDelay = store.busy || !doctor
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (_) => EditCareDialog(store: store, careCase: c),
              );
        List<Widget> delayTab() => [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '지연·알림',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton(
                onPressed: openDelay,
                child: const Text('예상시간 수정'),
              ),
              const SizedBox(width: 6),
              OutlinedButton(onPressed: openDelay, child: const Text('지연 안내')),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            doctor
                ? '예상시간을 옮기거나 지연 안내 문구를 승인하면 환자 앱에 알림이 가요. 내부 사유는 적지 않습니다.'
                : '예상시간 수정과 지연 안내 승인은 담당 의사만 할 수 있어요.',
            style: const TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: section('지연 안내·공개', [
                    item('최신 입실 예상', timeRange(c.expectedMin, c.expectedMax)),
                    item('환자 안내', c.message),
                    item('갱신 시각', clockTime(c.updatedAt)),
                    Text(
                      stageMessage(c.stage),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: section('최근 알림', [
                    if (caseAlerts.isEmpty)
                      const Text(
                        '이 환자에게 보낸 알림이 아직 없어요.',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    for (final a in caseAlerts)
                      item(
                        clockTime(
                          DateTime.tryParse('${a['created_at']}') ??
                              c.updatedAt,
                        ),
                        '${a['title'] ?? '변경된 내용 확인'}',
                      ),
                  ]),
                ),
              ],
            ),
          ),
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 304,
              child: panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '선택한 환자',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xfff5f8fb),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (store.roomPosition(c) != null)
                            Text(
                              '${store.roomPosition(c)} · ${c.name}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            '${c.displayNo}  ·  ${c.sex ?? '성별 확인 중'} ${c.age == null ? '' : '${c.age}세'}',
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            c.stage.label,
                            style: const TextStyle(
                              color: Color(0xff13865e),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          item('진료과', c.departmentCode ?? '확인 중'),
                          item('담당의', c.surgeonName ?? '확인 중'),
                          item('수술방', '배정 ${c.roomLabel}'),
                          Text(
                            '현재 배정 · ${c.roomLabel}',
                            key: const ValueKey('selected-patient-room'),
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: store.busy || !c.stage.canChangeRoom
                                ? null
                                : () => _changeRoom(c),
                            child: const Text('수술방 변경'),
                          ),
                          if (!c.stage.canChangeRoom)
                            const Text(
                              '입실 이후에는 수술방을 변경할 수 없습니다.',
                              style: TextStyle(fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      '같은 날 담당 환자',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final other in store.cases)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        selected: other.id == c.id,
                        title: Text(other.name),
                        subtitle: Text(
                          '${other.roomLabel} · ${other.stage.label}',
                        ),
                        onTap: () => setState(() {
                          selectedCaseId = other.id;
                          detailTab = 0;
                        }),
                      ),
                    const SizedBox(height: 24),
                    const Divider(),
                    const Text(
                      '담당 관계와 역할에 따라 허용된 정보와 변경 동작만 표시됩니다.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${c.departmentCode ?? '진료과 확인 중'} · ${c.surgeonName ?? '담당의 확인 중'} · ${c.roomLabel}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '현재 단계 ${c.stage.label} · ${clockTime(c.updatedAt)} 갱신',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (canAdvance)
                          FilledButton(
                            onPressed: store.busy
                                ? null
                                : () => _advance(context, c),
                            child: Text('${c.stage.next!.label} 단계로 변경'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          Expanded(
                            child: TextButton(
                              onPressed: () => setState(() => detailTab = i),
                              style: TextButton.styleFrom(
                                backgroundColor: detailTab == i
                                    ? const Color(0xffe8f2fa)
                                    : null,
                              ),
                              child: Text(
                                tabs[i],
                                style: TextStyle(
                                  fontWeight: detailTab == i
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Divider(height: 2),
                    const SizedBox(height: 12),
                    if (detailTab == 0) ...[
                      const Text(
                        '진행 단계',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final stage in CareStage.flow)
                            Expanded(
                              child: Container(
                                margin: const EdgeInsets.only(right: 5),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: stage == c.stage
                                      ? const Color(0xffe7f3ff)
                                      : stage.index < c.stage.index
                                      ? const Color(0xfff0f3f6)
                                      : Colors.white,
                                  border: Border.all(
                                    color: stage == c.stage
                                        ? const Color(0xff3185c7)
                                        : border,
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      stage.index < c.stage.index
                                          ? '완료'
                                          : stage == c.stage
                                          ? '현재'
                                          : '예정',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: muted,
                                      ),
                                    ),
                                    Text(
                                      stage.label,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final e in [
                            ('예정 입실', '확정 일정 없음'),
                            ('최신 예상', timeRange(c.expectedMin, c.expectedMax)),
                            ('예상 종료', timeRange(c.surgeryMin, c.surgeryMax)),
                            ('정리·소독', '수술방 상태 확인'),
                          ])
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.$1,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    e.$2,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      section('수술·회진 일정', [
                        item('수술방', c.roomLabel),
                        item('예상 입실', timeRange(c.expectedMin, c.expectedMax)),
                        item('예상 종료', timeRange(c.surgeryMin, c.surgeryMax)),
                        item('회진 예상', timeRange(c.roundsMin, c.roundsMax)),
                        link(
                          '수술·회진 일정 변경',
                          store.busy || !doctor
                              ? null
                              : () => _edit(context, c, 'schedule'),
                        ),
                      ]),
                    ],
                    if (detailTab == 1) ...[
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: section('수술·입원', [
                                item('수술방', c.roomLabel),
                                item('진료과', c.departmentCode ?? '확인 중'),
                                item('담당의', c.surgeonName ?? '확인 중'),
                                item(
                                  '예상 종료',
                                  timeRange(c.surgeryMin, c.surgeryMax),
                                ),
                              ]),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: section('담당의 방문·면담', [
                                item(
                                  '회진 예상',
                                  timeRange(c.roundsMin, c.roundsMax),
                                ),
                                item('면담', c.meeting),
                                link(
                                  '환자 안내 갱신',
                                  store.busy
                                      ? null
                                      : () => _edit(context, c, 'guidance'),
                                ),
                              ]),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      section('선택된 처방·수액', [
                        item('복약', medication ?? '등록된 안내 없음'),
                        item('수액', infusion ?? '등록된 안내 없음'),
                        link('처방·수액 자세히', () => setState(() => detailTab = 3)),
                      ]),
                    ],
                    if (detailTab == 2) ...delayTab(),
                    if (detailTab == 3) ...rxTab(),
                    const SizedBox(height: 12),
                    section('앱 공개 미리보기', [
                      Text(
                        '환자 앱 · ${stageMessage(c.stage)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(c.message, style: const TextStyle(fontSize: 12)),
                      Text(
                        '보호자 앱 · 공유 허용 범위에 따라 표시',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      if (store.previewRoleSwitch)
                        link('환자 앱 열기', () => _patientPreview(context)),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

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
              Text(c.roomSummary(position: store.roomPosition(c))),
              const SizedBox(height: 16),
              Text(
                '현재 배정 · ${c.roomLabel}',
                key: const ValueKey('selected-patient-room'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: store.busy || !c.stage.canChangeRoom
                    ? null
                    : () => _changeRoom(c),
                child: const Text('수술방 변경'),
              ),
              if (!c.stage.canChangeRoom)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    '입실 이후에는 수술방을 변경할 수 없습니다.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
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
                  c.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(c.roomLabel),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (store.canAdvance(c.stage, caseId: c.id))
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
                      child: const Text('환자 안내 갱신'),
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
                const Text('진행·일정     수술·입원     지연·알림     처방·수액'),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final stage in CareStage.flow)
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
                      if (store.previewRoleSwitch)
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
    final next = c.stage.next!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StaffModal(
        title: '단계 변경',
        subtitle: staffSubtitle(c),
        width: 480,
        primaryLabel: '${next.label} 단계로 변경',
        onPrimary: () => Navigator.pop(context, true),
        onCancel: () => Navigator.pop(context, false),
        children: [
          StaffStatRow(
            StaffStat('현재 단계', c.stage.label),
            StaffStat('다음 단계', next.label, highlight: true),
            arrow: true,
          ),
          Text(
            '변경하면 환자 앱의 전체 여정과 수술 진행 화면이 ${next.label} 단계로 바뀌고, 환자에게 알림이 갑니다.',
            style: const TextStyle(fontSize: 14, color: staffSlate),
          ),
          const StaffNotice('단계는 정해진 순서대로 한 단계씩만 바꿀 수 있어요.'),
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
  final formKey = GlobalKey<FormState>();
  late final fields = <String, TextEditingController>{
    if (widget.kind == 'guidance')
      for (final e in guidanceLabels.entries)
        e.key: TextEditingController(
          text:
              e.key == 'water' &&
                  !{'확인 중', '허용', '불허'}.contains(widget.c.guidance[e.key])
              ? '확인 중'
              : widget.c.guidance[e.key] ?? '',
        )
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
    if (saving || !(formKey.currentState?.validate() ?? false)) return;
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
          payload[k] = parseSeoulScheduleInput(
            payload[k] as String,
          ).toIso8601String();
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

  Widget _input(MapEntry<String, TextEditingController> e) {
    if (e.key == 'water') {
      return StaffField(
        label: '물 허용 여부',
        child: DropdownButtonFormField<String>(
          key: const ValueKey('water-guidance'),
          initialValue: {'확인 중', '허용', '불허'}.contains(e.value.text)
              ? e.value.text
              : '확인 중',
          icon: staffIcon('chev_down'),
          items: const [
            DropdownMenuItem(value: '확인 중', child: Text('확인 중')),
            DropdownMenuItem(value: '허용', child: Text('허용')),
            DropdownMenuItem(value: '불허', child: Text('불허')),
          ],
          onChanged: saving ? null : (value) => e.value.text = value ?? '확인 중',
        ),
      );
    }
    if (e.key.endsWith('_min') || e.key.endsWith('_max')) {
      return SeoulDateTimeField(
        key: ValueKey(e.key),
        controller: e.value,
        enabled: !saving,
        label: {
          'surgery_min': '수술 종료 예상 · 이르면',
          'surgery_max': '수술 종료 예상 · 늦으면',
          'rounds_min': '회진 예상 · 이르면',
          'rounds_max': '회진 예상 · 늦으면',
        }[e.key]!,
      );
    }
    return StaffField(
      label: guidanceLabels[e.key] ?? '면담 안내',
      child: TextField(
        key: ValueKey('field-${e.key}'),
        controller: e.value,
        enabled: !saving,
        maxLength: 500,
        decoration: InputDecoration(
          counterText: '',
          hintText: widget.kind == 'guidance' ? '비워 두면 ‘확인 중’' : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guidance = widget.kind == 'guidance';
    final entries = fields.entries.toList();
    return StaffModal(
      title: guidance ? '환자 공개 안내 갱신' : '수술·회진 일정 변경',
      subtitle: staffSubtitle(widget.c),
      width: guidance ? 640 : 560,
      busy: saving,
      primaryLabel: saving ? '저장 중…' : '저장하고 환자에게 반영',
      onPrimary: _save,
      children: [
        Form(
          key: formKey,
          child: guidance
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '확인된 안내만 입력하세요. 비워 둔 항목은 환자 앱에 ‘확인 중’으로 표시됩니다.',
                      style: TextStyle(fontSize: 14, color: staffSlate),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, box) {
                        final width = box.maxWidth >= 480
                            ? (box.maxWidth - 16) / 2
                            : box.maxWidth;
                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final e in entries)
                              SizedBox(width: width, child: _input(e)),
                          ],
                        );
                      },
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in entries) ...[
                      _input(e),
                      const SizedBox(height: 16),
                    ],
                    const Text(
                      '한국 시간 기준 · 이르면 시각이 늦으면 시각보다 앞서야 해요.',
                      style: TextStyle(fontSize: 12, color: staffSub),
                    ),
                  ],
                ),
        ),
        StaffNotice(
          guidance
              ? '저장하면 환자 앱 안내 탭과 알림에 바로 반영됩니다.'
              : '저장하면 환자 앱 일정 화면과 알림에 바로 반영됩니다.',
        ),
        if (error != null) StaffNotice(error!, warning: true),
      ],
    );
  }
}
