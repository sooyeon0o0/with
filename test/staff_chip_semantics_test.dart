import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gyeot/ui/common/staff_modal.dart';

/// Screen readers must be able to activate an enabled StaffChip (room and
/// time-shift pickers), and a disabled one must expose no tap action.
void main() {
  testWidgets('enabled StaffChip exposes a semantic tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              StaffChip(
                key: const ValueKey('on'),
                label: '6번',
                sub: '운영 중',
                onTap: () => taps++,
              ),
              const StaffChip(key: ValueKey('off'), label: '3번', sub: '미개설'),
            ],
          ),
        ),
      ),
    );
    final on = tester.getSemantics(find.byKey(const ValueKey('on')));
    expect(on.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.tap(find.semantics.byLabel('6번 운영 중'));
    await tester.pump();
    expect(taps, 1);
    final off = tester.getSemantics(find.byKey(const ValueKey('off')));
    expect(off.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });
}
