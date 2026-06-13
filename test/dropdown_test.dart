// Contract: DropdownOptionsController owns the option list, selection, and
// open/closed state; the field rebuilds when any of those change.
// InteractiveTextField renders host-supplied option/menu builders only —
// no Material/Cupertino dependency.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('DropdownOptionsController', () {
    test('options setter notifies listeners', () {
      final ctrl = DropdownOptionsController<String>(
        options: const [DropdownOption(value: 'a')],
      );
      addTearDown(ctrl.dispose);
      int notified = 0;
      ctrl.addListener(() => notified++);

      ctrl.options = const [
        DropdownOption(value: 'a'),
        DropdownOption(value: 'b'),
      ];
      expect(ctrl.options.length, 2);
      expect(notified, 1);
    });

    test('open/close/toggle update isOpen and notify', () {
      final ctrl = DropdownOptionsController<int>();
      addTearDown(ctrl.dispose);
      int notified = 0;
      ctrl.addListener(() => notified++);

      ctrl.open();
      expect(ctrl.isOpen, isTrue);
      ctrl.open();
      expect(notified, 1, reason: 'no-op open should not notify');
      ctrl.close();
      expect(ctrl.isOpen, isFalse);
      ctrl.toggle();
      expect(ctrl.isOpen, isTrue);
      ctrl.toggle();
      expect(ctrl.isOpen, isFalse);
    });

    test('select closes by default and updates selectedValue', () {
      final ctrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'a'),
          DropdownOption(value: 'b'),
        ],
        isOpen: true,
      );
      addTearDown(ctrl.dispose);

      ctrl.select('b');
      expect(ctrl.selectedValue, 'b');
      expect(ctrl.isOpen, isFalse);
    });

    test('select with closeAfter: false keeps the menu open', () {
      final ctrl = DropdownOptionsController<String>(
        options: const [DropdownOption(value: 'a')],
        isOpen: true,
      );
      addTearDown(ctrl.dispose);

      ctrl.select('a', closeAfter: false);
      expect(ctrl.selectedValue, 'a');
      expect(ctrl.isOpen, isTrue);
    });

    test('selectedOption resolves the option matching selectedValue', () {
      final ctrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'a', label: 'A'),
          DropdownOption(value: 'b', label: 'B'),
        ],
        selectedValue: 'b',
      );
      addTearDown(ctrl.dispose);
      expect(ctrl.selectedOption?.label, 'B');
    });
  });

  group('InteractiveTextField dropdown integration', () {
    testWidgets('opens overlay when controller opens and shows option rows',
        (tester) async {
      final textCtrl = InteractiveTextController(text: '');
      final dropCtrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'enabled', label: 'enabled'),
          DropdownOption(value: 'disabled', label: 'disabled'),
        ],
      );
      addTearDown(textCtrl.dispose);
      addTearDown(dropCtrl.dispose);

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: textCtrl,
            dropdownOptionsController: dropCtrl,
            dropdownOptionBuilder: (ctx, option, selected) => Container(
              key: ValueKey('row-${option.value}'),
              padding: const EdgeInsets.all(8),
              color: selected
                  ? const Color(0xFFE0F2FE)
                  : const Color(0x00000000),
              child: Text(option.label ?? '${option.value}'),
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('row-enabled')), findsNothing);
      dropCtrl.open();
      await tester.pump();
      expect(find.byKey(const ValueKey('row-enabled')), findsOneWidget);
      expect(find.byKey(const ValueKey('row-disabled')), findsOneWidget);
    });

    testWidgets('tapping an option calls select and closes', (tester) async {
      final textCtrl = InteractiveTextController(text: '');
      final dropCtrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'one', label: 'one'),
          DropdownOption(value: 'two', label: 'two'),
        ],
        isOpen: true,
      );
      addTearDown(textCtrl.dispose);
      addTearDown(dropCtrl.dispose);

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: textCtrl,
            dropdownOptionsController: dropCtrl,
            dropdownDismissOnTapOutside: false,
            dropdownOptionBuilder: (ctx, option, selected) => Container(
              key: ValueKey('row-${option.value}'),
              padding: const EdgeInsets.all(8),
              child: Text(option.label!),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('row-two')));
      await tester.pump();
      expect(dropCtrl.selectedValue, 'two');
      expect(dropCtrl.isOpen, isFalse);
    });

    testWidgets('disabled options are not selectable', (tester) async {
      final textCtrl = InteractiveTextController(text: '');
      final dropCtrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'on', label: 'on'),
          DropdownOption(value: 'off', label: 'off', enabled: false),
        ],
        isOpen: true,
      );
      addTearDown(textCtrl.dispose);
      addTearDown(dropCtrl.dispose);

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: textCtrl,
            dropdownOptionsController: dropCtrl,
            dropdownDismissOnTapOutside: false,
            dropdownOptionBuilder: (ctx, option, selected) => Container(
              key: ValueKey('row-${option.value}'),
              padding: const EdgeInsets.all(8),
              child: Text(option.label!),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('row-off')));
      await tester.pump();
      expect(dropCtrl.selectedValue, isNull);
      expect(dropCtrl.isOpen, isTrue);
    });

    testWidgets('controller swap rewires listeners', (tester) async {
      final textCtrl = InteractiveTextController(text: '');
      final firstDrop = DropdownOptionsController<String>(
        options: const [DropdownOption(value: 'x')],
      );
      final secondDrop = DropdownOptionsController<String>(
        options: const [DropdownOption(value: 'y')],
      );
      addTearDown(textCtrl.dispose);
      addTearDown(firstDrop.dispose);
      addTearDown(secondDrop.dispose);

      DropdownOptionsController active = firstDrop;
      late StateSetter setter;

      await tester.pumpWidget(
        _Host(
          child: StatefulBuilder(
            builder: (context, setState) {
              setter = setState;
              return InteractiveTextField(
                controller: textCtrl,
                dropdownOptionsController: active,
                dropdownDismissOnTapOutside: false,
                dropdownOptionBuilder: (ctx, option, selected) => Container(
                  key: ValueKey('row-${option.value}'),
                  padding: const EdgeInsets.all(8),
                  child: Text(option.label ?? '${option.value}'),
                ),
              );
            },
          ),
        ),
      );
      setter(() => active = secondDrop);
      await tester.pump();
      secondDrop.open();
      await tester.pump();
      expect(find.byKey(const ValueKey('row-y')), findsOneWidget);
      expect(find.byKey(const ValueKey('row-x')), findsNothing);
    });
  });
}

class _Host extends StatelessWidget {
  const _Host({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 400, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
