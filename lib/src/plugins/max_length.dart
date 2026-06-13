import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../plugin.dart';
import '../plugin_context.dart';

/// Caps the editor's text at [maxLength] UTF-16 code units and exposes the
/// current length as a [ValueListenable] so hosts can paint live counters
/// without manually listening to the controller.
///
/// Unlike a length-limiting `TextInputFormatter`, this plugin truncates
/// *inside the controller* by rewriting writes that would exceed the cap —
/// paste, IME composition, programmatic mutation are all clamped. The
/// cursor is repositioned safely after a clamp; the clamp itself is
/// surrogate-pair-safe (it backs off one code unit when the cut would
/// land inside a high-surrogate / low-surrogate pair, so emoji are never
/// split into invalid UTF-16).
///
/// If the controller already holds text exceeding [maxLength] when the
/// plugin attaches *and* [enforce] is true, the existing text is clamped
/// immediately so the plugin's contract holds from t=0. With
/// `enforce: false` the initial text is preserved verbatim (and
/// [isOverCap] is true).
///
/// ```dart
/// final maxLen = MaxLengthPlugin(maxLength: 80);
/// final controller = InteractiveTextController(plugins: [maxLen]);
///
/// ListenableBuilder(
///   listenable: maxLen.currentLengthListenable,
///   builder: (_, __) => Text('${maxLen.currentLength}/${maxLen.maxLength}'),
/// );
/// ```
class MaxLengthPlugin extends InteractiveTextPlugin {
  MaxLengthPlugin({required this.maxLength, this.enforce = true})
      : assert(maxLength > 0, 'maxLength must be > 0');

  /// Hard cap on the controller's text length.
  final int maxLength;

  /// When false, the plugin tracks the current length but does not clamp.
  /// Useful for "warn at length, don't reject" UX.
  final bool enforce;

  final ValueNotifier<int> _currentLength = ValueNotifier<int>(0);

  /// Listenable current character count. Backed by a [ValueNotifier], which
  /// dedups equal writes — listeners fire when the length *changes*, not on
  /// every keystroke. (Replacing `'abc'` with `'xyz'` won't notify.)
  ValueListenable<int> get currentLengthListenable => _currentLength;

  /// Current character count.
  int get currentLength => _currentLength.value;

  /// Remaining capacity. Negative when [enforce] is false and the user
  /// is over budget.
  int get remaining => maxLength - _currentLength.value;

  /// True when the current text is exactly at the cap or above.
  bool get isAtCap => _currentLength.value >= maxLength;

  /// True when the current text is strictly above the cap. Only ever true
  /// when [enforce] is false (otherwise the clamp prevents going over).
  /// Useful for "warn-but-don't-block" UX that wants to distinguish "at
  /// limit, still OK" from "over limit, not OK".
  bool get isOverCap => _currentLength.value > maxLength;

  @override
  TextEditingValue transformValue(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!enforce) return newValue;
    if (newValue.text.length <= maxLength) return newValue;
    final clamped = _safeClamp(newValue.text);
    final offset = newValue.selection.extent.offset.clamp(0, clamped.length);
    return newValue.copyWith(
      text: clamped,
      selection: TextSelection.collapsed(offset: offset),
      composing: TextRange.empty,
    );
  }

  /// Clamp [text] to at most [maxLength] UTF-16 code units without
  /// splitting a surrogate pair (which would produce invalid UTF-16).
  String _safeClamp(String text) {
    var end = maxLength;
    if (end <= 0) return '';
    if (end >= text.length) return text;
    final code = text.codeUnitAt(end - 1);
    // High surrogate at the cut means its low-surrogate partner is the next
    // code unit. Drop the high surrogate to keep the result valid.
    if (code >= 0xD800 && code <= 0xDBFF) end--;
    return text.substring(0, end);
  }

  @override
  void onAttach() {
    final state = context.readEditorState();
    final initialText = state.text;
    if (enforce && initialText.length > maxLength) {
      // Clamp existing text so the cap holds from t=0. The transformValue
      // path will re-run when we writeValue, but with the clamped value
      // `length <= maxLength` so the second pass is a no-op.
      final clamped = _safeClamp(initialText);
      final offset = state.selection.extent.offset.clamp(0, clamped.length);
      context.writeValue(
        TextEditingValue(
          text: clamped,
          selection: TextSelection.collapsed(offset: offset),
        ),
      );
      _currentLength.value = clamped.length;
    } else {
      _currentLength.value = initialText.length;
    }
  }

  @override
  void onTextChanged(TextChange change) {
    _currentLength.value = change.newText.length;
  }

  @override
  void onDetach() {
    _currentLength.dispose();
    super.onDetach();
  }
}
