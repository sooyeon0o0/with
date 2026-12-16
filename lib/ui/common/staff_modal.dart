import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/models/care_case.dart';

/// Shared look for the staff web edit popups.
/// Figma: `web/with -ui ux` › `최종본 · 수정 팝업`.
const staffInk = Color(0xff17212f);
const staffSlate = Color(0xff334155);
const staffSub = Color(0xff536273);
const staffLine = Color(0xffc9d2de);
const staffDivider = Color(0xffe2e8f0);
const staffBrand = Color(0xff0b6fb8);
const staffTint = Color(0xffe7f2fb);
const staffRed = Color(0xffb42318);
const _webIcons = 'assets/figma/final_ui/web';

Widget staffIcon(String name, {double size = 16, Color color = staffSub}) =>
    SvgPicture.asset(
      '$_webIcons/web_$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );

String staffSubtitle(CareCase c) =>
    '${c.name} · ${c.displayNo} · ${c.roomLabel} · 현재 ${c.stage.label}';

OutlineInputBorder _border(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

/// Input look used inside the popups (label sits above the box).
ThemeData staffFormTheme(ThemeData base) => base.copyWith(
  textTheme: base.textTheme.copyWith(
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      fontSize: 14,
      color: staffInk,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: 14,
      color: staffInk,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    hintStyle: const TextStyle(color: Color(0xff94a3b8), fontSize: 14),
    border: _border(staffLine),
    enabledBorder: _border(staffLine),
    disabledBorder: _border(staffDivider),
    focusedBorder: _border(staffBrand, 1.5),
    errorBorder: _border(staffRed),
    focusedErrorBorder: _border(staffRed, 1.5),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: staffInk,
      side: const BorderSide(color: staffLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      alignment: Alignment.centerLeft,
    ),
  ),
);

class StaffModal extends StatelessWidget {
  const StaffModal({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.primaryLabel,
    required this.onPrimary,
    this.width = 560,
    this.busy = false,
    this.onCancel,
  });
  final String title, subtitle, primaryLabel;
  final List<Widget> children;
  final VoidCallback? onPrimary;
  final VoidCallback? onCancel;
  final double width;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cancel = busy ? null : onCancel ?? () => Navigator.of(context).pop();
    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xffd6dde5)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Theme(
            data: staffFormTheme(Theme.of(context)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: staffInk,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 13,
                                color: staffSub,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: '닫기',
                        onPressed: cancel,
                        icon: staffIcon('x', size: 20, color: staffSub),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: staffDivider),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0) const SizedBox(height: 16),
                          children[i],
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xfff8fafc),
                    border: Border(top: BorderSide(color: staffDivider)),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: cancel,
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('취소'),
                      ),
                      FilledButton(
                        onPressed: busy ? null : onPrimary,
                        style: FilledButton.styleFrom(
                          backgroundColor: staffBrand,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(primaryLabel),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StaffNotice extends StatelessWidget {
  const StaffNotice(this.text, {super.key, this.warning = false});
  final String text;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: warning ? const Color(0xfffff8f7) : staffTint,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: warning ? staffRed : staffBrand,
      ),
    ),
  );
}

/// Before/after summary box (e.g. 현재 단계 → 다음 단계).
class StaffStat extends StatelessWidget {
  const StaffStat(
    this.caption,
    this.value, {
    super.key,
    this.highlight = false,
  });
  final String caption, value;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: highlight ? staffTint : const Color(0xfff3f6f8),
      borderRadius: BorderRadius.circular(8),
      border: highlight ? Border.all(color: staffBrand) : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          style: TextStyle(
            fontSize: 12,
            color: highlight ? staffBrand : staffSub,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: highlight ? staffBrand : staffInk,
          ),
        ),
      ],
    ),
  );
}

/// Two boxes side by side with an arrow between when [arrow] is set.
class StaffStatRow extends StatelessWidget {
  const StaffStatRow(this.before, this.after, {super.key, this.arrow = false});
  final StaffStat before, after;
  final bool arrow;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: before),
      if (arrow)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            '→',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: staffSub,
            ),
          ),
        )
      else
        const SizedBox(width: 12),
      Expanded(child: after),
    ],
  );
}

class StaffLabel extends StatelessWidget {
  const StaffLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: staffSlate,
    ),
  );
}

/// Label above an input, merged so screen readers announce them together.
class StaffField extends StatelessWidget {
  const StaffField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [StaffLabel(label), const SizedBox(height: 6), child],
    ),
  );
}

/// Selectable choice (time shift, operating room). [onTap] null = disabled.
class StaffChip extends StatelessWidget {
  const StaffChip({
    super.key,
    required this.label,
    this.sub,
    this.selected = false,
    this.onTap,
    this.width,
  });
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback? onTap;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null && !selected;
    final fg = selected
        ? staffBrand
        : disabled
        ? const Color(0xff94a3b8)
        : staffInk;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: sub == null ? label : '$label $sub',
      // excludeSemantics drops the InkWell's tap action, so expose it here
      // or screen-reader users cannot pick a room or a time shift.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? staffTint
            : disabled
            ? const Color(0xfff3f6f8)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected
                ? staffBrand
                : disabled
                ? staffDivider
                : staffLine,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            width: width,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: fg,
                  ),
                ),
                if (sub != null)
                  Text(
                    sub!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: selected || disabled ? fg : staffSub,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
