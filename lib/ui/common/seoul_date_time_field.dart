import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'staff_modal.dart';

/// Accepts 2030 / 930 / 20:30 and rejects out-of-range clock values.
String? normalizeClockInput(String text) {
  final value = text.trim();
  String hour, minute;
  if (RegExp(r'^\d{3,4}$').hasMatch(value)) {
    hour = value.substring(0, value.length - 2);
    minute = value.substring(value.length - 2);
  } else if (RegExp(r'^\d{1,2}:\d{1,2}$').hasMatch(value)) {
    final parts = value.split(':');
    hour = parts[0];
    minute = parts[1];
  } else {
    return null;
  }
  if (int.parse(hour) > 23 || int.parse(minute) > 59) return null;
  return '${hour.padLeft(2, '0')}:${minute.padLeft(2, '0')}';
}

DateTime parseSeoulScheduleInput(String input) {
  final parts = input.split('T');
  if (parts.length != 2) throw const FormatException('invalid date/time');
  final clock = normalizeClockInput(parts[1]);
  if (clock == null) throw const FormatException('invalid clock');
  final date = DateTime.parse(parts[0]);
  if (date.toIso8601String().substring(0, 10) != parts[0]) {
    throw const FormatException('invalid date');
  }
  return DateTime.parse('${parts[0]}T$clock:00+09:00').toUtc();
}

class SeoulDateTimeField extends StatefulWidget {
  const SeoulDateTimeField({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
  });
  final TextEditingController controller;
  final String label;
  final bool enabled;

  @override
  State<SeoulDateTimeField> createState() => _SeoulDateTimeFieldState();
}

class _SeoulDateTimeFieldState extends State<SeoulDateTimeField> {
  late DateTime date;
  late final TextEditingController clock;
  final clockKey = GlobalKey<FormFieldState<String>>();
  bool dropdown = false;
  int hour = 0, minute = 0;

  @override
  void initState() {
    super.initState();
    final initial = DateTime.parse(widget.controller.text);
    date = DateTime(initial.year, initial.month, initial.day);
    hour = initial.hour;
    minute = initial.minute;
    clock = TextEditingController(text: _clockText());
  }

  String _clockText() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  String get dateText => date.toIso8601String().substring(0, 10);
  void sync() => widget.controller.text = '${dateText}T${clock.text}';

  bool normalize() {
    final value = normalizeClockInput(clock.text);
    if (value == null) {
      clockKey.currentState?.validate();
      return false;
    }
    clock.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    hour = int.parse(value.substring(0, 2));
    minute = int.parse(value.substring(3));
    sync();
    return true;
  }

  Future<void> selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: '${widget.label} · 날짜 선택',
      cancelText: '취소',
      confirmText: '선택',
    );
    if (!mounted || selected == null) return;
    setState(() => date = selected);
    sync();
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StaffLabel(widget.label),
      const SizedBox(height: 6),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: widget.enabled ? selectDate : null,
              icon: staffIcon('calendar'),
              label: Text(dateText),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Focus(
              onFocusChange: (focused) {
                if (!focused) normalize();
              },
              child: TextFormField(
                key: clockKey,
                controller: clock,
                enabled: widget.enabled && !dropdown,
                keyboardType: TextInputType.datetime,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9:]')),
                  LengthLimitingTextInputFormatter(5),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    if (RegExp(r'^\d{4}$').hasMatch(newValue.text)) {
                      final text =
                          '${newValue.text.substring(0, 2)}:${newValue.text.substring(2)}';
                      return TextEditingValue(
                        text: text,
                        selection: const TextSelection.collapsed(offset: 5),
                      );
                    }
                    return newValue;
                  }),
                ],
                decoration: InputDecoration(
                  hintText: '20:30 또는 2030',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(12),
                    child: staffIcon('clock'),
                  ),
                  prefixIconConstraints: const BoxConstraints(),
                ),
                validator: (value) => normalizeClockInput(value ?? '') == null
                    ? '00:00~23:59로 입력해 주세요.'
                    : null,
                onChanged: (_) => sync(),
                onEditingComplete: normalize,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            style: IconButton.styleFrom(
              side: const BorderSide(color: staffLine),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            tooltip: dropdown ? '직접 입력으로 전환' : '시·분 선택 열기',
            onPressed: !widget.enabled
                ? null
                : () {
                    if (!dropdown && !normalize()) return;
                    FocusScope.of(context).unfocus();
                    setState(() => dropdown = !dropdown);
                  },
            icon: RotatedBox(
              quarterTurns: dropdown ? 2 : 0,
              child: staffIcon('chev_down'),
            ),
          ),
        ],
      ),
      if (dropdown) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            for (final isHour in [true, false]) ...[
              if (!isHour) const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: isHour ? hour : minute,
                  decoration: InputDecoration(
                    labelText: isHour ? '시 (00~23)' : '분 (00~59)',
                  ),
                  isExpanded: true,
                  items: [
                    for (var n = 0; n < (isHour ? 24 : 60); n++)
                      DropdownMenuItem(
                        value: n,
                        child: Text(n.toString().padLeft(2, '0')),
                      ),
                  ],
                  onChanged: !widget.enabled
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() {
                            if (isHour) {
                              hour = value;
                            } else {
                              minute = value;
                            }
                            clock.text = _clockText();
                          });
                          sync();
                        },
                ),
              ),
            ],
          ],
        ),
      ],
    ],
  );
}
