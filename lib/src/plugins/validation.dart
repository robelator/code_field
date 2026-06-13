import 'dart:async';

import 'package:flutter/foundation.dart';

import '../plugin.dart';
import '../plugin_context.dart';

/// When the [ValidationPlugin] re-runs its validator.
enum ValidationTrigger {
  /// Every keystroke. Cheap for sync validators, can spam for async ones.
  onChange,

  /// Every keystroke, debounced. Default — good for both sync and async.
  onChangeDebounced,

  /// Never automatically — host calls [ValidationPlugin.validateNow].
  manual,
}

/// Returns `null` when valid, or a human error message when invalid.
typedef Validator = FutureOr<String?> Function(String text);

/// Live form validation. Re-runs [validate] on text changes and exposes the
/// result as a [ValueListenable] so the host can paint error text, swap
/// border colours, disable submit, or react however it likes.
///
/// Pair with [InteractiveTextField.errorText] for one-line wire-up:
///
/// ```dart
/// final controller = InteractiveTextController(
///   plugins: [ValidationPlugin(validate: CommonValidators.email())],
/// );
/// final validation = controller.findPlugin<ValidationPlugin>()!;
///
/// // In build:
/// ListenableBuilder(
///   listenable: validation.errorListenable,
///   builder: (_, __) => InteractiveTextField(
///     controller: controller,
///     errorText: validation.error,
///     hint: 'Email',
///   ),
/// );
/// ```
///
/// For async validators (server-side username availability, slow regex
/// passes), also listen to [isValidatingListenable] to show a spinner or
/// disable the submit button while a check is in flight.
class ValidationPlugin extends InteractiveTextPlugin {
  ValidationPlugin({
    required this.validate,
    this.trigger = ValidationTrigger.onChangeDebounced,
    this.debounce = const Duration(milliseconds: 300),
    this.validateOnAttach = false,
    this.validateOnFirstChange = true,
    this.onError,
  });

  /// The validator. Returns `null` for valid; an error message for invalid.
  final Validator validate;

  /// When to re-run the validator. See [ValidationTrigger].
  final ValidationTrigger trigger;

  /// Debounce window when [trigger] is [ValidationTrigger.onChangeDebounced].
  final Duration debounce;

  /// Run [validate] in the next microtask after attach (i.e. before the
  /// next frame). Off by default to avoid showing "Required" on a field
  /// the user hasn't touched.
  final bool validateOnAttach;

  /// When false, the first text-change event is ignored. Useful for the
  /// common "don't yell at the user until they've started typing" pattern.
  /// Defaults to true (validate from the first change).
  final bool validateOnFirstChange;

  /// Called when [validate] throws (sync or async). The returned string
  /// becomes the error message; return `null` to clear the error. When
  /// unset, throws fall through to a generic "Validation failed" message
  /// so a network blip never crashes the typing zone.
  final String? Function(Object error, StackTrace stackTrace)? onError;

  final ValueNotifier<String?> _errorNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<bool> _isValidatingNotifier = ValueNotifier<bool>(false);
  Timer? _debounceTimer;
  int _generation = 0;
  bool _seenFirstChange = false;

  /// Listenable error message. `null` means valid; non-null is the message.
  ValueListenable<String?> get errorListenable => _errorNotifier;

  /// Listenable "validation in flight" flag. Flips to `true` when [validate]
  /// is invoked and back to `false` when its future settles (success, error,
  /// or supersession). Sync validators flip it through across a single
  /// microtask boundary — listeners may briefly observe `true`, which is
  /// fine for spinner UIs but worth knowing if you build assertions around
  /// it.
  ValueListenable<bool> get isValidatingListenable => _isValidatingNotifier;

  /// Current error message, or `null` if valid (or not yet validated).
  String? get error => _errorNotifier.value;

  /// Whether an async validation pass is currently in flight.
  bool get isValidating => _isValidatingNotifier.value;

  /// Convenience: whether the field is currently considered valid. Note
  /// this is `true` even when nothing has been validated yet — combine
  /// with [validateOnAttach] / [validateNow] if you need a hard "we have
  /// run at least once" signal.
  bool get isValid => _errorNotifier.value == null;

  @override
  void onAttach() {
    if (validateOnAttach) {
      // Use a microtask so the controller has finished hooking up listeners
      // before the first validation runs.
      scheduleMicrotask(_run);
    }
  }

  @override
  void onTextChanged(TextChange change) {
    if (!_seenFirstChange) {
      _seenFirstChange = true;
      if (!validateOnFirstChange) return;
    }
    switch (trigger) {
      case ValidationTrigger.onChange:
        _run();
      case ValidationTrigger.onChangeDebounced:
        _debounceTimer?.cancel();
        _debounceTimer = Timer(debounce, _run);
      case ValidationTrigger.manual:
        break;
    }
  }

  /// Run the validator now and return its result. Safe to call any time;
  /// updates [errorListenable] and [isValidatingListenable].
  Future<String?> validateNow() => _run();

  /// Reset the error to null (e.g. on form reset). Cancels any in-flight
  /// async validation so a late result can't repaint a stale error.
  void clearError() {
    _generation++;
    _debounceTimer?.cancel();
    _isValidatingNotifier.value = false;
    _errorNotifier.value = null;
  }

  Future<String?> _run() async {
    if (!isAttached) return null;
    final gen = ++_generation;
    final state = context.readEditorState();
    _isValidatingNotifier.value = true;
    String? result;
    try {
      result = await Future.value(validate(state.text));
    } catch (error, stackTrace) {
      // Validator threw — convert to an error message via [onError] (or
      // fall back) so the typing zone never sees an uncaught throw.
      // Explicitly check for [onError] so a hook that intentionally returns
      // null can clear the error; `?? 'Validation failed'` would coerce
      // that null back into the fallback.
      if (isAttached && gen == _generation) {
        result = onError == null
            ? 'Validation failed'
            : onError!(error, stackTrace);
      }
    }
    if (!isAttached || gen != _generation) return null;
    // Set the error *before* clearing the spinner so a host that listens
    // to both notifiers (e.g. via `Listenable.merge([...])`) sees the
    // new error already in place by the time the spinner stops.
    _errorNotifier.value = result;
    _isValidatingNotifier.value = false;
    return result;
  }

  @override
  void onDetach() {
    _debounceTimer?.cancel();
    // Bumping the generation makes any in-flight `_run` bail at its
    // post-await guard instead of touching the now-null PluginContext.
    _generation++;
    _errorNotifier.dispose();
    _isValidatingNotifier.dispose();
    super.onDetach();
  }
}

/// Drop-in validators for the most common form fields. All are pure
/// functions returning [Validator]s, so they compose freely with
/// [CommonValidators.compose].
///
/// **Internationalisation.** Every validator's user-facing message is a
/// parameter with an English default. To localise, pass the translated
/// string at the call site (typically routed through your app's `S.of(...)`
/// / `AppLocalizations` / `i18n` lookup). The validators themselves never
/// read locale state, so they remain pure functions safe to construct
/// outside the widget tree.
abstract final class CommonValidators {
  /// Rejects empty / whitespace-only text.
  static Validator nonEmpty([String message = 'Required']) {
    return (text) => text.trim().isEmpty ? message : null;
  }

  /// Validates an email per a pragmatic RFC-5322 subset that handles the
  /// vast majority of real-world addresses (plus-tags, dots, subdomains).
  /// Returns `null` for empty input — combine with [nonEmpty] when the
  /// field is required.
  static Validator email([String message = 'Enter a valid email']) {
    final regex = RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+"
      r'@[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?'
      r'(\.[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$',
    );
    return (text) {
      if (text.isEmpty) return null;
      return regex.hasMatch(text) ? null : message;
    };
  }

  /// Password rules. All checks are optional; the default is "at least 8".
  static Validator password({
    int minLength = 8,
    bool requireUppercase = false,
    bool requireLowercase = false,
    bool requireDigit = false,
    bool requireSpecial = false,
    String? tooShortMessage,
    String missingUppercaseMessage = 'Add an uppercase letter',
    String missingLowercaseMessage = 'Add a lowercase letter',
    String missingDigitMessage = 'Add a digit',
    String missingSpecialMessage = 'Add a special character',
  }) {
    final upper = RegExp(r'[A-Z]');
    final lower = RegExp(r'[a-z]');
    final digit = RegExp(r'\d');
    final special = RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\];`~]');
    return (text) {
      if (text.length < minLength) {
        return tooShortMessage ?? 'At least $minLength characters';
      }
      if (requireUppercase && !upper.hasMatch(text)) return missingUppercaseMessage;
      if (requireLowercase && !lower.hasMatch(text)) return missingLowercaseMessage;
      if (requireDigit && !digit.hasMatch(text)) return missingDigitMessage;
      if (requireSpecial && !special.hasMatch(text)) return missingSpecialMessage;
      return null;
    };
  }

  /// Validates against a custom [RegExp]. Returns `null` for empty input —
  /// combine with [nonEmpty] when the field is required.
  static Validator matches(RegExp pattern, [String message = 'Invalid format']) {
    return (text) {
      if (text.isEmpty) return null;
      return pattern.hasMatch(text) ? null : message;
    };
  }

  /// Reject text shorter than [min] characters.
  static Validator minLength(int min, [String? message]) {
    return (text) => text.length < min
        ? (message ?? 'At least $min characters')
        : null;
  }

  /// Reject text longer than [max] characters. (For *enforcing* a cap as
  /// the user types, use `MaxLengthPlugin` instead.)
  static Validator maxLength(int max, [String? message]) {
    return (text) => text.length > max
        ? (message ?? 'At most $max characters')
        : null;
  }

  /// Numeric content. Tune with [allowDecimals] (e.g. prices, weights) and
  /// [allowNegative] (e.g. temperatures). Returns `null` for empty input.
  static Validator numeric({
    bool allowDecimals = true,
    bool allowNegative = true,
    String message = 'Enter a number',
  }) {
    final intPart = allowNegative ? r'-?\d+' : r'\d+';
    final fractionPart = allowDecimals ? r'(\.\d+)?' : '';
    final regex = RegExp('^$intPart$fractionPart\$');
    return (text) {
      if (text.isEmpty) return null;
      return regex.hasMatch(text) ? null : message;
    };
  }

  /// Numeric range. Pairs cleanly with [numeric] when composed:
  /// `compose([numeric(), inRange(0, 100)])`. Returns `null` for empty
  /// input and for non-numeric input (so the parse error stays the
  /// [numeric] validator's job).
  static Validator inRange(
    num min,
    num max, {
    bool inclusive = true,
    String? message,
  }) {
    return (text) {
      if (text.isEmpty) return null;
      final n = num.tryParse(text);
      if (n == null) return null;
      final ok = inclusive ? (n >= min && n <= max) : (n > min && n < max);
      if (ok) return null;
      return message ?? 'Must be between $min and $max';
    };
  }

  /// E.164-style phone number (`+` followed by 1–15 digits).
  static Validator phoneE164([String message = 'Enter a valid phone number']) {
    final regex = RegExp(r'^\+[1-9]\d{1,14}$');
    return (text) {
      if (text.isEmpty) return null;
      return regex.hasMatch(text) ? null : message;
    };
  }

  /// HTTP / HTTPS URL with a host segment.
  static Validator url([String message = 'Enter a valid URL']) {
    final regex = RegExp(
      r'^https?:\/\/[^\s/$.?#].[^\s]*$',
      caseSensitive: false,
    );
    return (text) {
      if (text.isEmpty) return null;
      return regex.hasMatch(text) ? null : message;
    };
  }

  /// Reject text that does not equal a fixed [value]. Useful for typed
  /// confirmation prompts ("type DELETE to confirm").
  static Validator equals(
    String value, [
    String message = 'Values do not match',
  ]) {
    return (text) {
      if (text.isEmpty) return null;
      return text == value ? null : message;
    };
  }

  /// Reject text that does not equal the *current* value returned by
  /// [getOther]. Reads via a callback so the validator always sees the
  /// latest other-field text — use for confirm-password / confirm-email
  /// flows where the "other" field changes over time.
  ///
  /// ```dart
  /// final password = InteractiveTextController();
  /// final confirm = InteractiveTextController(
  ///   plugins: [
  ///     ValidationPlugin(
  ///       validate: CommonValidators.confirmMatches(() => password.text),
  ///     ),
  ///   ],
  /// );
  /// ```
  static Validator confirmMatches(
    String Function() getOther, [
    String message = 'Values do not match',
  ]) {
    return (text) {
      if (text.isEmpty) return null;
      return text == getOther() ? null : message;
    };
  }

  /// Run [validators] in order; return the first failure, or `null` if
  /// they all pass.
  static Validator compose(List<Validator> validators) {
    return (text) async {
      for (final v in validators) {
        final result = await Future.value(v(text));
        if (result != null) return result;
      }
      return null;
    };
  }
}
