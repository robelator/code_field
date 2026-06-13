import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('hint', () {
    testWidgets('renders when text is empty, vanishes when filled',
        (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            hint: 'Email',
          ),
        ),
      );
      expect(find.text('Email'), findsOneWidget);
      controller.text = 'x';
      await tester.pump();
      expect(find.text('Email'), findsNothing);
    });

    testWidgets('hintWidget overrides hint when both supplied', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            hint: 'plain hint',
            hintWidget: Row(
              key: const ValueKey('rich-hint'),
              children: const [
                SizedBox(width: 12, height: 12),
                Text('custom hint'),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('rich-hint')), findsOneWidget);
      expect(find.text('custom hint'), findsOneWidget);
      // The string-form hint should not be rendered when hintWidget wins.
      expect(find.text('plain hint'), findsNothing);
    });

    testWidgets('hintWidget vanishes when text is non-empty', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            hintWidget: const Text('rich', key: ValueKey('rich')),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('rich')), findsOneWidget);
      controller.text = 'x';
      await tester.pump();
      expect(find.byKey(const ValueKey('rich')), findsNothing);
    });

    testWidgets('hintWidget renders at its natural size (no Positioned.fill)',
        (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            maxLines: 4,
            hintWidget: const SizedBox(
              key: ValueKey('hintbox'),
              width: 40,
              height: 20,
            ),
          ),
        ),
      );
      // Natural-size hint widget should keep its 40x20 — Positioned.fill
      // would have stretched it to the editor area instead.
      final size = tester.getSize(find.byKey(const ValueKey('hintbox')));
      expect(size.width, 40);
      expect(size.height, 20);
    });

    testWidgets('tall hintWidget does NOT grow a single-line field',
        (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);

      // First, measure a baseline single-line field with NO hint.
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            key: const ValueKey('field'),
            controller: controller,
          ),
        ),
      );
      final baselineHeight =
          tester.getSize(find.byKey(const ValueKey('field'))).height;

      // Now put in a deliberately tall hint widget. Field height must
      // not jump to match the hint — Positioned(0,0) decouples the
      // hint from Stack intrinsic sizing.
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            key: const ValueKey('field'),
            controller: controller,
            hintWidget: const SizedBox(
              width: 40,
              height: 200,
            ),
          ),
        ),
      );
      final hintedHeight =
          tester.getSize(find.byKey(const ValueKey('field'))).height;
      expect(
        hintedHeight,
        baselineHeight,
        reason: 'tall hintWidget must not affect editor height; got '
            '$hintedHeight vs baseline $baselineHeight',
      );
    });

    testWidgets('hint aligns to topRight under ambient RTL Directionality',
        (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: 400,
                      height: 60,
                      child: InteractiveTextField(
                        controller: controller,
                        // textDirection NOT supplied — must inherit ambient.
                        hint: 'hint',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      // The hint Text should land at the right edge of the editor area in
      // an RTL context (because TextAlign.start in RTL = right).
      final hintCenter = tester.getCenter(find.text('hint'));
      final fieldCenter = tester.getCenter(find.byType(InteractiveTextField));
      expect(
        hintCenter.dx > fieldCenter.dx,
        isTrue,
        reason: 'hint should be right of field centre in RTL, got '
            'hint=${hintCenter.dx}, field=${fieldCenter.dx}',
      );
    });

    testWidgets('honours hintStyle override', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            hint: 'Pick one',
            hintStyle: const TextStyle(fontSize: 22, color: Color(0xFF112233)),
          ),
        ),
      );
      final text = tester.widget<Text>(find.text('Pick one'));
      expect(text.style?.fontSize, 22);
      expect(text.style?.color, const Color(0xFF112233));
    });
  });

  group('errorText', () {
    testWidgets('appears below the field when non-null', (tester) async {
      final controller = InteractiveTextController(text: 'foo');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            errorText: 'Something is wrong',
          ),
        ),
      );
      expect(find.text('Something is wrong'), findsOneWidget);
    });

    testWidgets('not rendered when null', (tester) async {
      final controller = InteractiveTextController(text: 'foo');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(controller: controller),
        ),
      );
      expect(find.text('Something is wrong'), findsNothing);
    });
  });

  group('inputFormatters / autofillHints / restorationId pass-through', () {
    testWidgets('inputFormatters reach the EditableText', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      final lengthLimit = LengthLimitingTextInputFormatter(4);
      final formatters = <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
        lengthLimit,
      ];
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            inputFormatters: formatters,
          ),
        ),
      );
      final e = tester.widget<EditableText>(find.byType(EditableText));
      // EditableText may prepend its own framework-level formatters
      // (composing-region cleanup, etc). Assert that ours are included
      // and that the length-limiter's `maxLength` survived.
      expect(e.inputFormatters, isNotNull);
      expect(e.inputFormatters!, containsAll(formatters));
      final survivors = e.inputFormatters!
          .whereType<LengthLimitingTextInputFormatter>()
          .toList();
      expect(survivors, contains(lengthLimit));
    });

    testWidgets('autofillHints reach the EditableText', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            autofillHints: const [AutofillHints.email],
          ),
        ),
      );
      final e = tester.widget<EditableText>(find.byType(EditableText));
      expect(e.autofillHints, const [AutofillHints.email]);
    });

    testWidgets('restorationId reaches the EditableText', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            restorationId: 'email_field',
          ),
        ),
      );
      final e = tester.widget<EditableText>(find.byType(EditableText));
      expect(e.restorationId, 'email_field');
    });

    testWidgets('obscuringCharacter reaches the EditableText', (tester) async {
      final controller = InteractiveTextController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: controller,
            obscureText: true,
            obscuringCharacter: '*',
          ),
        ),
      );
      final e = tester.widget<EditableText>(find.byType(EditableText));
      expect(e.obscuringCharacter, '*');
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
