import 'package:flutter/widgets.dart';

/// Convenience [ValueNotifier] for an [InteractiveTextField]'s obscure-text
/// state with explicit verbs ([toggle], [reveal], [obscure]). Wire it into
/// the field via `obscureTextNotifier:` and into a tap target via
/// [ObscureTextToggle].
///
/// This class is purely a convenience — anywhere this controller is
/// accepted, a bare `ValueNotifier<bool>` works too, so a host can drive
/// obscure state from any boolean source (a settings store, a focus
/// listener, a parent's notifier).
///
/// ```dart
/// final obscure = ObscureTextController(initiallyObscured: true);
///
/// InteractiveTextField(
///   controller: textController,
///   obscureTextNotifier: obscure,
///   trailing: ObscureTextToggle(
///     notifier: obscure,
///     iconBuilder: (context, isObscured) {
///       // Plug in whichever icon family the host app uses — Material,
///       // Cupertino, a glyph font, custom paint. The package itself ships
///       // no icons.
///       return YourIcon(isObscured ? 'eye-slash' : 'eye');
///     },
///   ),
/// );
/// ```
class ObscureTextController extends ValueNotifier<bool> {
  ObscureTextController({bool initiallyObscured = true})
      : super(initiallyObscured);

  /// Whether the bound field currently obscures its text.
  bool get isObscured => value;

  set isObscured(bool obscured) => value = obscured;

  /// Flip [isObscured]. Wire to the tap on an eye / mask button.
  void toggle() => value = !value;

  /// Force the field to reveal its text.
  void reveal() => value = false;

  /// Force the field to obscure its text.
  void obscure() => value = true;
}

/// Convenience widget that pairs a `ValueNotifier<bool>` (typically an
/// [ObscureTextController], but any notifier works) with a tap handler
/// and rebuilds the icon when the notifier flips.
///
/// The host supplies [iconBuilder] so any icon family works — Material,
/// Cupertino, a glyph font, custom paint. The package itself ships no
/// icons.
class ObscureTextToggle extends StatelessWidget {
  const ObscureTextToggle({
    super.key,
    required this.notifier,
    required this.iconBuilder,
    this.behavior = HitTestBehavior.opaque,
    this.mouseCursor = SystemMouseCursors.click,
    this.tooltipObscured,
    this.tooltipRevealed,
    this.padding = const EdgeInsets.all(4.0),
  });

  /// The obscure-state notifier driven by this toggle. Accepts the package's
  /// [ObscureTextController] or any bare `ValueNotifier<bool>`.
  final ValueNotifier<bool> notifier;

  /// Builds the icon for the current notifier value. Called whenever the
  /// notifier flips.
  final Widget Function(BuildContext context, bool isObscured) iconBuilder;

  final HitTestBehavior behavior;
  final MouseCursor mouseCursor;

  /// Optional Semantics label when the field is currently obscured. A
  /// screen reader would announce this when the user lands on the toggle.
  /// Pair with [tooltipRevealed] so the label flips with the state.
  final String? tooltipObscured;

  /// Optional Semantics label when the field is currently revealed.
  final String? tooltipRevealed;

  /// Tap hit-area padding around the icon.
  final EdgeInsetsGeometry padding;

  void _flip() => notifier.value = !notifier.value;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: mouseCursor,
      child: GestureDetector(
        behavior: behavior,
        onTap: _flip,
        child: Padding(
          padding: padding,
          child: ValueListenableBuilder<bool>(
            valueListenable: notifier,
            builder: (context, isObscured, _) {
              final tooltip = isObscured ? tooltipObscured : tooltipRevealed;
              return Semantics(
                button: true,
                toggled: isObscured,
                label: tooltip,
                child: iconBuilder(context, isObscured),
              );
            },
          ),
        ),
      ),
    );
  }
}
