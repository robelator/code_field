import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('ObscureTextController', () {
    test('defaults to obscured', () {
      final c = ObscureTextController();
      expect(c.isObscured, isTrue);
      expect(c.value, isTrue);
    });

    test('toggle flips state and notifies', () {
      final c = ObscureTextController();
      var fires = 0;
      c.addListener(() => fires++);
      c.toggle();
      expect(c.isObscured, isFalse);
      expect(fires, 1);
      c.toggle();
      expect(c.isObscured, isTrue);
      expect(fires, 2);
    });

    test('reveal / obscure are explicit', () {
      final c = ObscureTextController(initiallyObscured: false);
      c.obscure();
      expect(c.isObscured, isTrue);
      c.reveal();
      expect(c.isObscured, isFalse);
    });
  });

  group('ObscureTextToggle widget', () {
    testWidgets('always provides Semantics(button, toggled) regardless of tooltips',
        (tester) async {
      final c = ObscureTextController();
      await tester.pumpWidget(
        _Host(
          child: ObscureTextToggle(
            notifier: c,
            iconBuilder: (context, isObscured) => const Text('eye'),
            // No tooltips supplied.
          ),
        ),
      );
      final semantics = tester.getSemantics(find.text('eye'));
      // isButton is a binary bool. isToggled is a Tristate (isTrue / isFalse
      // / isNull) since "this widget is toggled" can be ambiguous.
      expect(semantics.flagsCollection.isButton, isTrue);
      expect(
        semantics.flagsCollection.isToggled.toString(),
        contains('isTrue'),
      );
      c.toggle();
      await tester.pump();
      final after = tester.getSemantics(find.text('eye'));
      expect(
        after.flagsCollection.isToggled.toString(),
        contains('isFalse'),
      );
    });

    testWidgets('uses tooltip as semantic label when provided', (tester) async {
      final c = ObscureTextController();
      await tester.pumpWidget(
        _Host(
          child: ObscureTextToggle(
            notifier: c,
            tooltipObscured: 'Show password',
            tooltipRevealed: 'Hide password',
            iconBuilder: (context, isObscured) => const Text('eye'),
          ),
        ),
      );
      expect(tester.getSemantics(find.text('eye')).label, contains('Show password'));
      c.toggle();
      await tester.pump();
      expect(tester.getSemantics(find.text('eye')).label, contains('Hide password'));
    });

    testWidgets('renders builder output and toggles on tap', (tester) async {
      final c = ObscureTextController();
      await tester.pumpWidget(
        _Host(
          child: ObscureTextToggle(
            notifier: c,
            iconBuilder: (context, isObscured) => Text(
              isObscured ? 'hidden' : 'shown',
              key: const ValueKey('eye'),
            ),
          ),
        ),
      );
      expect(find.text('hidden'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('eye')));
      await tester.pump();
      expect(find.text('shown'), findsOneWidget);
      expect(c.isObscured, isFalse);
    });
  });

  group('ObscureTextToggle accepts a plain ValueNotifier<bool>', () {
    testWidgets('works without ObscureTextController', (tester) async {
      final notifier = ValueNotifier<bool>(true);
      addTearDown(notifier.dispose);
      await tester.pumpWidget(
        _Host(
          child: ObscureTextToggle(
            notifier: notifier,
            iconBuilder: (context, isObscured) => Text(
              isObscured ? 'hidden' : 'shown',
              key: const ValueKey('eye'),
            ),
          ),
        ),
      );
      expect(find.text('hidden'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('eye')));
      await tester.pump();
      expect(find.text('shown'), findsOneWidget);
      expect(notifier.value, isFalse);
    });
  });

  group('field obscureTextNotifier integration', () {
    testWidgets('field follows notifier value', (tester) async {
      final textController = InteractiveTextController(text: 'secret123');
      final obscure = ObscureTextController(initiallyObscured: true);
      addTearDown(textController.dispose);

      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: textController,
            obscureTextNotifier: obscure,
            // Static flag would otherwise hide the override.
          ),
        ),
      );

      EditableText findEditable() =>
          tester.widget<EditableText>(find.byType(EditableText));

      expect(findEditable().obscureText, isTrue);
      obscure.toggle();
      await tester.pump();
      expect(findEditable().obscureText, isFalse);
    });

    testWidgets('static obscureText still works when notifier is null',
        (tester) async {
      final textController = InteractiveTextController(text: 'plain');
      addTearDown(textController.dispose);
      await tester.pumpWidget(
        _Host(
          child: InteractiveTextField(
            controller: textController,
            obscureText: true,
          ),
        ),
      );
      final e = tester.widget<EditableText>(find.byType(EditableText));
      expect(e.obscureText, isTrue);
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
