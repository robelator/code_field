import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('ValidationPlugin', () {
    test('runs validator on text change (sync)', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text == 'good' ? null : 'bad',
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      expect(plugin.error, isNull);
      controller.text = 'nope';
      // onChange = no debounce, but result is async (FutureOr).
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, 'bad');
      controller.text = 'good';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, isNull);
    });

    test('debounced trigger waits before validating', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text.length < 3 ? 'short' : null,
        trigger: ValidationTrigger.onChangeDebounced,
        debounce: const Duration(milliseconds: 50),
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'a';
      controller.text = 'ab';
      controller.text = 'abc';
      // Before debounce fires, no validation has happened.
      expect(plugin.error, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(plugin.error, isNull); // 3 chars, valid
    });

    test('manual trigger only validates via validateNow()', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text.isEmpty ? 'empty' : null,
        trigger: ValidationTrigger.manual,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, isNull); // not auto-validated
      controller.clear();
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, isNull);

      await plugin.validateNow();
      expect(plugin.error, 'empty');
    });

    test('clearError resets state', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text.isEmpty ? 'empty' : null,
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(text: 'x', plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.clear();
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, 'empty');
      plugin.clearError();
      expect(plugin.error, isNull);
    });

    test('errorListenable notifies subscribers', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text.isEmpty ? 'required' : null,
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(text: 'a', plugins: [plugin]);
      addTearDown(controller.dispose);

      final seen = <String?>[];
      plugin.errorListenable.addListener(() => seen.add(plugin.error));
      controller.clear();
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['required']);
      controller.text = 'hi';
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['required', null]);
    });

    test('async validators race correctly (only last result wins)', () async {
      var callCount = 0;
      final plugin = ValidationPlugin(
        validate: (text) async {
          final myCall = ++callCount;
          // Earlier calls take longer to resolve.
          await Future<void>.delayed(
            Duration(milliseconds: 120 - myCall * 30),
          );
          return text == 'good' ? null : 'bad';
        },
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      // Three real text changes, each kicks off a validator run.
      controller.text = 'a';
      controller.text = 'ab';
      controller.text = 'good';
      await Future<void>.delayed(const Duration(milliseconds: 200));
      // Only the last invocation's result should be recorded.
      expect(plugin.error, isNull);
      expect(callCount, 3);
    });
  });

  group('ValidationPlugin.onError', () {
    test('sync throw falls back to default message', () async {
      final plugin = ValidationPlugin(
        validate: (text) => throw StateError('boom'),
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, 'Validation failed');
      expect(plugin.isValidating, isFalse);
    });

    test('async throw falls back to default message', () async {
      final plugin = ValidationPlugin(
        validate: (text) async {
          throw StateError('boom');
        },
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, 'Validation failed');
      expect(plugin.isValidating, isFalse);
    });

    test('onError can produce a custom message', () async {
      final plugin = ValidationPlugin(
        validate: (text) => throw const FormatException('bad format'),
        trigger: ValidationTrigger.onChange,
        onError: (error, _) => error is FormatException
            ? 'Bad format: ${error.message}'
            : null,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, 'Bad format: bad format');
    });

    test('onError returning null clears the error', () async {
      final plugin = ValidationPlugin(
        validate: (text) => throw StateError('boom'),
        trigger: ValidationTrigger.onChange,
        onError: (_, _) => null,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, isNull);
    });
  });

  group('ValidationPlugin.isValidating', () {
    test('flips while async validator awaits, settles after', () async {
      final completer = Completer<String?>();
      final plugin = ValidationPlugin(
        validate: (text) => completer.future,
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      expect(plugin.isValidating, isFalse);
      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.isValidating, isTrue);
      completer.complete('nope');
      await Future<void>.delayed(Duration.zero);
      expect(plugin.isValidating, isFalse);
      expect(plugin.error, 'nope');
    });

    test('flips back to false synchronously for sync validators', () async {
      final plugin = ValidationPlugin(
        validate: (text) => text.isEmpty ? 'bad' : null,
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'ok';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.isValidating, isFalse);
    });

    test('clearError cancels in-flight and clears spinner', () async {
      final completer = Completer<String?>();
      final plugin = ValidationPlugin(
        validate: (text) => completer.future,
        trigger: ValidationTrigger.onChange,
      );
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'x';
      await Future<void>.delayed(Duration.zero);
      expect(plugin.isValidating, isTrue);
      plugin.clearError();
      expect(plugin.isValidating, isFalse);
      expect(plugin.error, isNull);
      // Now resolve the completer; the post-await guard should drop it.
      completer.complete('stale-result');
      await Future<void>.delayed(Duration.zero);
      expect(plugin.error, isNull); // not clobbered by stale result
    });
  });

  group('CommonValidators', () {
    test('nonEmpty', () {
      final v = CommonValidators.nonEmpty();
      expect(v(''), 'Required');
      expect(v('   '), 'Required');
      expect(v('x'), isNull);
    });

    test('email', () {
      final v = CommonValidators.email();
      expect(v(''), isNull); // empty passes; combine with nonEmpty
      expect(v('a@b.co'), isNull);
      expect(v('first.last+tag@sub.example.com'), isNull);
      expect(v('not-an-email'), 'Enter a valid email');
      expect(v('a@b'), 'Enter a valid email');
      expect(v('@b.co'), 'Enter a valid email');
    });

    test('password', () {
      final v = CommonValidators.password(
        minLength: 8,
        requireUppercase: true,
        requireDigit: true,
      );
      expect(v('short'), 'At least 8 characters');
      expect(v('alllowercase'), 'Add an uppercase letter');
      expect(v('NoDigitsHere'), 'Add a digit');
      expect(v('Allgood1'), isNull);
    });

    test('matches', () {
      final v = CommonValidators.matches(RegExp(r'^\d{4}$'), 'four digits');
      expect(v(''), isNull);
      expect(v('1234'), isNull);
      expect(v('12'), 'four digits');
      expect(v('abcd'), 'four digits');
    });

    test('phoneE164', () {
      final v = CommonValidators.phoneE164();
      expect(v(''), isNull);
      expect(v('+12025551234'), isNull);
      expect(v('5551234'), 'Enter a valid phone number');
      expect(v('+0123'), 'Enter a valid phone number');
    });

    test('url', () {
      final v = CommonValidators.url();
      expect(v(''), isNull);
      expect(v('https://example.com'), isNull);
      expect(v('http://example.com/path?q=1'), isNull);
      expect(v('example.com'), 'Enter a valid URL');
      expect(v('ftp://example.com'), 'Enter a valid URL');
    });

    test('numeric integers only', () {
      final v = CommonValidators.numeric(allowDecimals: false);
      expect(v(''), isNull);
      expect(v('42'), isNull);
      expect(v('-7'), isNull);
      expect(v('3.14'), 'Enter a number');
      expect(v('abc'), 'Enter a number');
    });

    test('numeric decimals + negatives', () {
      final v = CommonValidators.numeric();
      expect(v('3.14'), isNull);
      expect(v('-3.14'), isNull);
      expect(v('-3'), isNull);
      expect(v('3.14.15'), 'Enter a number');
    });

    test('numeric positive-only', () {
      final v = CommonValidators.numeric(allowNegative: false);
      expect(v('3.14'), isNull);
      expect(v('-3.14'), 'Enter a number');
    });

    test('inRange inclusive vs exclusive', () {
      final inclusive = CommonValidators.inRange(0, 10);
      expect(inclusive('0'), isNull);
      expect(inclusive('10'), isNull);
      expect(inclusive('11'), 'Must be between 0 and 10');
      expect(inclusive('hello'), isNull); // non-numeric → skip (caller's job)

      final exclusive = CommonValidators.inRange(0, 10, inclusive: false);
      expect(exclusive('0'), 'Must be between 0 and 10');
      expect(exclusive('10'), 'Must be between 0 and 10');
      expect(exclusive('5'), isNull);
    });

    test('equals fixed value', () {
      final v = CommonValidators.equals('DELETE');
      expect(v(''), isNull);
      expect(v('DELETE'), isNull);
      expect(v('delete'), 'Values do not match');
    });

    test('confirmMatches reads other value at validation time', () {
      var other = 'first';
      final v = CommonValidators.confirmMatches(() => other);
      expect(v('first'), isNull);
      other = 'second';
      expect(v('first'), 'Values do not match');
      expect(v('second'), isNull);
    });

    test('compose runs in order, returns first failure', () async {
      final v = CommonValidators.compose([
        CommonValidators.nonEmpty(),
        CommonValidators.email(),
      ]);
      expect(await v(''), 'Required');
      expect(await v('nope'), 'Enter a valid email');
      expect(await v('a@b.co'), isNull);
    });
  });
}
