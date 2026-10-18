import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../app/figma_assets.dart';
import '../../core/models/care_case.dart';
import '../../core/models/patient_update.dart';
import '../../services/demo_store.dart';

const figmaBlue = Color(0xff00749e);
const figmaMuted = Color(0xff5b6063);
const figmaWarning = Color(0xfffae8d6);

String clockTime(DateTime? value) =>
    value == null ? '확인 중' : seoulTime(value).split(' ').last;
String timeRange(DateTime? min, DateTime? max, {DateTime? now}) {
  if (min == null || max == null) return '예상시간 재산정 중';
  final today = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 9));
  final first = min.toUtc().add(const Duration(hours: 9));
  final last = max.toUtc().add(const Duration(hours: 9));
  if (first.year != today.year ||
      first.month != today.month ||
      first.day != today.day ||
      last.year != first.year ||
      last.month != first.month ||
      last.day != first.day) {
    return '${seoulTime(min)}–${seoulTime(max)}';
  }
  return '${clockTime(min)}–${clockTime(max)}';
}

String stageMessage(CareStage stage) => switch (stage) {
  CareStage.surgery => '수술 진행 중',
  CareStage.recovery => '회복실에서 관찰 중',
  CareStage.ward => '병실 복귀 완료',
  _ => '${stage.label} 단계',
};

String guidanceText(CareCase c, String key) {
  if (key == 'rounds' && c.roundsMin != null) {
    return timeRange(c.roundsMin, c.roundsMax);
  }
  if (key == 'meeting' && c.meeting != '확정 일정 없음') return c.meeting;
  return c.guidance[key] ?? '의료진 확인 중';
}

Widget figmaIcon(String screen, String name) {
  final asset = figmaAssets['${screen}_$name'] ?? figmaAssets['patient_$name'];
  return asset == null
      ? const SizedBox(width: 24, height: 24)
      : SvgPicture.asset(asset, width: 24, height: 24);
}

class PatientFrame extends StatelessWidget {
  const PatientFrame({
    super.key,
    required this.store,
    required this.screen,
    required this.navigate,
    this.caseId,
  });
  final DemoStore store;
  final String screen;
  final String? caseId;
  final ValueChanged<String> navigate;

  @override
  Widget build(BuildContext context) {
    if (store.loading) return const Center(child: CircularProgressIndicator());
    if (store.error != null || store.cases.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(store.error ?? '조회 가능한 일정이 없습니다.'),
              TextButton(
                onPressed: store.reconnect,
                child: const Text('다시 확인'),
              ),
            ],
          ),
        ),
      );
    }
    final c = store.cases.firstWhere(
      (c) => c.id == caseId,
      orElse: () => store.cases.first,
    );
    final page =
        screen == 'surgery' && c.stage.index >= CareStage.recovery.index
        ? c.stage.name
        : screen;
    final titles = {
      'patient': '${c.name}님, 안녕하세요',
      'surgery': '나의 여정',
      'recovery': '회복실 단계 안내',
      'ward': '병실 단계 안내',
      'guidance': '오늘의 안내',
      'patientDelay': '입실 예상시간 안내',
      'patientAfterSchedule': '수술·회진 일정 안내',
      'patientAlerts': '알림',
    };
    final descriptions = {
      'patient': '오늘의 일정',
      'surgery': '수술 준비부터 병실 회복까지 함께해요',
      'recovery': '수술 종료 후 회복실에서 관찰 중이에요',
      'ward': '회복실 관찰 후 병실로 이동했어요',
      'guidance': '금식·복약·회진·면담 안내를 확인해요',
      'patientDelay': '입실 전 안내',
      'patientAfterSchedule': '${clockTime(c.updatedAt)} 갱신',
      'patientAlerts': '수술 단계와 일정 변경을 확인해요',
    };
    final now = DateTime.now().toUtc().add(const Duration(hours: 9));
    return ColoredBox(
      color: const Color(0xfff3f3f3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${now.month}월 ${now.day}일     ·     가상 데이터 시연',
              style: const TextStyle(
                fontSize: 16,
                height: 1.375,
                color: figmaMuted,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (page == 'patientAlerts')
                    TextButton(
                      onPressed: () => navigate('patient'),
                      child: const Text('←', style: TextStyle(fontSize: 30)),
                    )
                  else
                    figmaIcon(page, 'imgHeartHandshake'),
                  if (page != 'patientAlerts')
                    const Text(
                      '곁',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: figmaBlue,
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '환자 · 시연',
                        style: TextStyle(color: figmaMuted, fontSize: 14),
                      ),
                      if (page != 'patientAlerts')
                        IconButton(
                          tooltip: '알림',
                          onPressed: () => navigate('patientAlerts'),
                          icon: figmaIcon(page, 'imgFrame'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              titles[page] ?? titles['patient']!,
              style: const TextStyle(
                fontSize: 32,
                height: 1.3125,
                fontWeight: FontWeight.w700,
                color: Color(0xff111111),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              descriptions[page] ?? '',
              style: const TextStyle(
                fontSize: 18,
                height: 1.333,
                fontWeight: FontWeight.w500,
                color: figmaMuted,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _content(c, page),
                ),
              ),
            ),
            if (page != 'patientAlerts') ...[
              const SizedBox(height: 12),
              _bottom(page),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _content(CareCase c, String page) {
    Widget blue(String title, String value, String detail) =>
        InfoPanel(title: title, value: value, detail: detail, color: figmaBlue);
    Widget action(String label, String target) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xffe6f7ff),
          foregroundColor: figmaBlue,
          minimumSize: const Size.fromHeight(56),
          shape: const RoundedRectangleBorder(),
        ),
        onPressed: () => navigate(target),
        child: Text(label, style: const TextStyle(fontSize: 18)),
      ),
    );
    final updated = '${clockTime(c.updatedAt)} 갱신 · 예상시간은 달라질 수 있어요';
    if (page == 'patientAlerts') {
      return [
        if (store.alerts.isEmpty)
          const InfoPanel(
            title: '변경 알림',
            value: '아직 새로운 알림이 없어요',
            detail: '의료진이 정보를 변경하면 이곳에서 확인할 수 있어요.',
          ),
        for (final alert in store.alerts.where((a) => a['case_id'] == c.id))
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              onTap: () => navigate(alert['screen'] as String),
              child: InfoPanel(
                title: '변경 알림',
                value: alert['title'] as String,
                detail:
                    '${clockTime(DateTime.parse(alert['created_at'] as String))} 갱신 · 자세히 보기 →',
              ),
            ),
          ),
        if (store.channel == 'patient')
          TextButton(
            onPressed: store.busy || store.acknowledgements[c.id] == c.version
                ? null
                : () => store.save(() => store.repository.acknowledge(c)),
            child: Text(
              store.acknowledgements[c.id] == c.version
                  ? '확인한 안내입니다'
                  : '안내를 확인했어요',
            ),
          ),
      ];
    }
    if (page == 'guidance') {
      return [
        for (final entry in guidanceLabels.entries.where(
          (e) => e.key != 'meeting',
        ))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InfoPanel(
              title: entry.key == 'rounds' ? '회진·면담 안내' : entry.value,
              value: guidanceText(c, entry.key),
              detail: entry.key == 'medication'
                  ? '투여 완료 여부는 의료진 확인 후 표시됩니다.'
                  : entry.key == 'rounds'
                  ? '면담 · ${guidanceText(c, 'meeting')}'
                  : '${clockTime(c.updatedAt)} 확인 · 변경될 수 있어요.',
              color: entry.key == 'fasting' ? figmaWarning : Colors.white,
            ),
          ),
        action('오늘 일정 확인하기', 'patient'),
      ];
    }
    if (page == 'patientDelay') {
      return [
        blue(
          '입실 예상시간 안내',
          '${timeRange(c.expectedMin, c.expectedMax)} 예상',
          '확정 시간은 의료진 확인 후 안내합니다.',
        ),
        const SizedBox(height: 16),
        InfoPanel(
          title: '일정 지연 안내',
          value: c.message,
          detail: '변경이 생기면 확인된 내용으로 다시 알려드려요.',
          color: figmaWarning,
        ),
        const SizedBox(height: 16),
        const InfoPanel(
          title: '다음 안내',
          value: '수술 진행 상태 확인',
          detail: '오늘 일정 화면에서 최신 상태를 확인해 주세요.',
        ),
        const SizedBox(height: 80),
        action('변경 알림 확인하기', 'patientAlerts'),
      ];
    }
    if (page == 'patientAfterSchedule') {
      return [
        blue(
          '수술 일정 안내',
          c.surgeryMin == null
              ? '수술 일정 확인 중'
              : '예상 종료 ${timeRange(c.surgeryMin, c.surgeryMax)}',
          updated,
        ),
        const SizedBox(height: 48),
        InfoPanel(
          title: '회진 일정 안내',
          value: timeRange(c.roundsMin, c.roundsMax),
          detail: '확인된 예상 범위이며 변경 시 알림으로 안내합니다.',
          color: figmaWarning,
        ),
        const SizedBox(height: 48),
        InfoPanel(
          title: '면담 일정 안내',
          value: c.meeting,
          detail: '의료진이 일정을 등록하면 알림으로 안내합니다.',
        ),
        const SizedBox(height: 40),
        action('변경 알림 확인하기', 'patientAlerts'),
      ];
    }
    if (page == 'recovery' || page == 'ward') {
      return [
        blue('현재 단계', stageMessage(c.stage), '${clockTime(c.updatedAt)} 갱신'),
        const SizedBox(height: 12),
        if (page == 'ward') ...[
          for (final key in ['rounds', 'medication', 'infusion'])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InfoPanel(
                title: guidanceLabels[key]!,
                value: c.guidance[key] ?? '확인된 안내 없음',
                detail: '${clockTime(c.updatedAt)} 확인',
              ),
            ),
        ],
        if (page == 'recovery') const SizedBox(height: 380),
        action('오늘 안내 보기', 'guidance'),
      ];
    }
    if (page == 'surgery') {
      return [
        blue('현재 수술 단계', stageMessage(c.stage), updated),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(30, 12, 30, 24),
          child: Column(
            children: [
              for (final stage in CareStage.values)
                SizedBox(
                  height: 46,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 18,
                        child: SvgPicture.asset(
                          figmaAssets['surgery_${stage.index < c.stage.index
                              ? 'imgEllipse1'
                              : stage == c.stage
                              ? 'imgEllipse6'
                              : 'imgEllipse8'}']!,
                          width: 12,
                          height: 12,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          stage.label,
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                      Text(
                        stage.index < c.stage.index
                            ? '완료'
                            : stage == c.stage
                            ? '진행 중'
                            : '예정',
                        style: TextStyle(
                          fontSize: 16,
                          color: stage.index < c.stage.index
                              ? const Color(0xff16a34a)
                              : stage == c.stage
                              ? const Color(0xffea580c)
                              : const Color(0xff94a3b8),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        action('오늘 안내 보기', 'guidance'),
      ];
    }
    return [
      blue(
        '현재 상태 · ${stageMessage(c.stage)}',
        c.surgeryMin == null
            ? '입실 예상 ${timeRange(c.expectedMin, c.expectedMax)}'
            : '예상 종료 ${timeRange(c.surgeryMin, c.surgeryMax)}',
        updated,
      ),
      const SizedBox(height: 8),
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '오늘의 일정',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            _row(
              '현재',
              stageMessage(c.stage),
              '가상 수술 A',
              c.stage.index >= CareStage.recovery.index ? '완료' : '진행 중',
            ),
            _row(
              clockTime(c.surgeryMin),
              '수술 종료 예상',
              timeRange(c.surgeryMin, c.surgeryMax),
              '예정',
            ),
            _row(
              '이후',
              '회복실 이동',
              '수술 후 상태 확인',
              c.stage.index >= CareStage.recovery.index ? '완료' : '예정',
            ),
            _row(
              '이후',
              '병실 복귀',
              '회복실 관찰 후 안내',
              c.stage == CareStage.ward ? '완료' : '예정',
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      InkWell(
        onTap: () => navigate('guidance'),
        child: const InfoPanel(
          title: '오늘 확인할 안내',
          value: '의료진 안내를 확인해 주세요',
          detail: '금식·복약·회진·면담 안내를 확인해요.',
        ),
      ),
      action('수술 과정 확인하기', 'surgery'),
      TextButton(
        onPressed: () => navigate('patientDelay'),
        child: const Text('입실 예상시간·지연 안내'),
      ),
      TextButton(
        onPressed: () => navigate('patientAfterSchedule'),
        child: const Text('수술·회진 일정 안내'),
      ),
    ];
  }

  Widget _row(String time, String title, String detail, String status) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(time, style: const TextStyle(fontSize: 13)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18)),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 14, color: figmaMuted),
                  ),
                ],
              ),
            ),
            Text(
              status,
              style: TextStyle(
                fontSize: 16,
                color: status == '진행 중'
                    ? const Color(0xffea580c)
                    : const Color(0xff94a3b8),
              ),
            ),
          ],
        ),
      );
  Widget _bottom(String page) {
    final selected = page == 'guidance'
        ? 2
        : {'surgery', 'recovery', 'ward'}.contains(page)
        ? 1
        : 0;
    return Row(
      children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Tooltip(
              message: i == 3
                  ? '보호자 동의 기능은 아직 준비 중입니다.'
                  : ['오늘', '나의 여정', '안내'][i],
              child: Material(
                color: i == selected ? const Color(0xffe5f5fc) : Colors.white,
                child: InkWell(
                  onTap: i == 3
                      ? null
                      : () => navigate(['patient', 'surgery', 'guidance'][i]),
                  child: SizedBox(
                    height: 68,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        figmaIcon(
                          page,
                          [
                            'imgHouse',
                            'imgListChecks',
                            'imgMapPin',
                            'imgShieldCheck',
                          ][i],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ['오늘', '나의 여정', '안내', '보호자 공유'][i],
                          style: TextStyle(
                            fontSize: 14,
                            color: i == selected
                                ? figmaBlue
                                : const Color(0xff64748b),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class InfoPanel extends StatelessWidget {
  const InfoPanel({
    super.key,
    required this.title,
    required this.value,
    required this.detail,
    this.color = Colors.white,
  });
  final String title, value, detail;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final foreground = color == figmaBlue
        ? Colors.white
        : color == figmaWarning
        ? const Color(0xff7a4735)
        : const Color(0xff111111);
    return Container(
      constraints: const BoxConstraints(minHeight: 122),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        border: color == Colors.white
            ? Border.all(color: const Color(0xffdddddd))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              height: 1.3,
              color: color == Colors.white ? figmaMuted : foreground,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            detail,
            style: TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: color == Colors.white ? figmaMuted : foreground,
            ),
          ),
        ],
      ),
    );
  }
}
