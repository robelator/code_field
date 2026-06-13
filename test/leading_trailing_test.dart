// Contract: leading/trailing slots render alongside the editor, do not
// steal focus from typing, and pass through pointer events to their own
// gesture handlers.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('leading/trailing slots', () {
    testWidgets('leading and trailing render and receive taps',
        (tester) async {
      final controller = InteractiveTextController(text: 'hello');
      addTearDown(controller.dispose);
      int leadingTaps = 0;
      int trailingTaps = 0;

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            leading: GestureDetector(
              key: const ValueKey('leading'),
              behavior: HitTestBehavior.opaque,
              onTap: () => leadingTaps++,
              child: const SizedBox(width: 24, height: 24),
            ),
            trailing: GestureDetector(
              key: const ValueKey('trailing'),
              behavior: HitTestBehavior.opaque,
              onTap: () => trailingTaps++,
              child: const SizedBox(width: 24, height: 24),
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('leading')), findsOneWidget);
      expect(find.byKey(const ValueKey('trailing')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('leading')));
      await tester.tap(find.byKey(const ValueKey('trailing')));
      expect(leadingTaps, 1);
      expect(trailingTaps, 1);
    });

    testWidgets('trailing icon can drive the dropdown controller',
        (tester) async {
      final textCtrl = InteractiveTextController(text: '');
      final dropCtrl = DropdownOptionsController<String>(
        options: const [
          DropdownOption(value: 'a', label: 'a'),
          DropdownOption(value: 'b', label: 'b'),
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
              child: Text(option.label!),
            ),
            trailing: GestureDetector(
              key: const ValueKey('trigger'),
              behavior: HitTestBehavior.opaque,
              onTap: dropCtrl.toggle,
              child: const SizedBox(width: 24, height: 24),
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('row-a')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('trigger')));
      await tester.pump();
      expect(find.byKey(const ValueKey('row-a')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('row-b')));
      await tester.pump();
      expect(dropCtrl.selectedValue, 'b');
      expect(dropCtrl.isOpen, isFalse);
    });

    testWidgets('readOnly + obscureText are honoured with slots present',
        (tester) async {
      final controller = InteractiveTextController(text: 'secret');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            readOnly: true,
            obscureText: true,
            autofocus: true,
            leading: const SizedBox(width: 24, height: 24),
            trailing: const SizedBox(width: 24, height: 24),
          ),
        ),
      );
      await tester.enterText(find.byType(InteractiveTextField), 'NEW');
      expect(controller.text, 'secret');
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
