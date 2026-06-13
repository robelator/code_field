import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

void main() {
  group('MaxLengthPlugin', () {
    test('clamps direct controller writes', () {
      final plugin = MaxLengthPlugin(maxLength: 5);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'abcdefghij';
      expect(controller.text, 'abcde');
      expect(plugin.currentLength, 5);
      expect(plugin.remaining, 0);
      expect(plugin.isAtCap, isTrue);
    });

    test('tracks length on every text change', () {
      final plugin = MaxLengthPlugin(maxLength: 10);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'a';
      expect(plugin.currentLength, 1);
      controller.text = 'ab';
      expect(plugin.currentLength, 2);
      controller.clear();
      expect(plugin.currentLength, 0);
    });

    test('enforce: false tracks but does not clamp', () {
      final plugin = MaxLengthPlugin(maxLength: 3, enforce: false);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'abcdef';
      expect(controller.text, 'abcdef');
      expect(plugin.currentLength, 6);
      expect(plugin.remaining, -3);
      expect(plugin.isAtCap, isTrue);
      expect(plugin.isOverCap, isTrue);
    });

    test('isAtCap / isOverCap distinguish "at" from "over"', () {
      final plugin = MaxLengthPlugin(maxLength: 3, enforce: false);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.text = 'ab';
      expect(plugin.isAtCap, isFalse);
      expect(plugin.isOverCap, isFalse);
      controller.text = 'abc';
      expect(plugin.isAtCap, isTrue);
      expect(plugin.isOverCap, isFalse);
      controller.text = 'abcd';
      expect(plugin.isAtCap, isTrue);
      expect(plugin.isOverCap, isTrue);
    });

    test('preserves cursor inside clamped range', () {
      final plugin = MaxLengthPlugin(maxLength: 5);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      controller.value = const TextEditingValue(
        text: 'abcdefghij',
        selection: TextSelection.collapsed(offset: 8),
      );
      expect(controller.text, 'abcde');
      expect(controller.selection.extent.offset, 5);
    });

    test('currentLengthListenable notifies', () {
      final plugin = MaxLengthPlugin(maxLength: 10);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);

      final seen = <int>[];
      plugin.currentLengthListenable.addListener(
        () => seen.add(plugin.currentLength),
      );
      controller.text = 'a';
      controller.text = 'ab';
      expect(seen, [1, 2]);
    });

    test('initial length picked up on attach', () {
      final plugin = MaxLengthPlugin(maxLength: 10);
      final controller = InteractiveTextController(
        text: 'hello',
        plugins: [plugin],
      );
      addTearDown(controller.dispose);
      expect(plugin.currentLength, 5);
    });

    test('clamps oversized initial text on attach', () {
      final plugin = MaxLengthPlugin(maxLength: 3);
      final controller = InteractiveTextController(
        text: 'hello world',
        plugins: [plugin],
      );
      addTearDown(controller.dispose);
      expect(controller.text, 'hel');
      expect(plugin.currentLength, 3);
    });

    test('initial text exactly at cap is preserved', () {
      final plugin = MaxLengthPlugin(maxLength: 5);
      final controller = InteractiveTextController(
        text: 'hello',
        plugins: [plugin],
      );
      addTearDown(controller.dispose);
      expect(controller.text, 'hello');
      expect(plugin.currentLength, 5);
    });

    test('does not split a surrogate pair', () {
      // 🎉 (U+1F389) is one code point = two UTF-16 code units.
      // text = '🎉🎉🎉' is 6 code units. Cap at 5 → safe clamp must back off
      // to 4 (two whole emoji) to avoid invalid UTF-16.
      final plugin = MaxLengthPlugin(maxLength: 5);
      final controller = InteractiveTextController(plugins: [plugin]);
      addTearDown(controller.dispose);
      controller.text = '🎉🎉🎉';
      expect(controller.text, '🎉🎉');
      expect(controller.text.length, 4);
    });

    test('enforce:false does not clamp oversized initial text', () {
      final plugin = MaxLengthPlugin(maxLength: 3, enforce: false);
      final controller = InteractiveTextController(
        text: 'hello',
        plugins: [plugin],
      );
      addTearDown(controller.dispose);
      expect(controller.text, 'hello');
      expect(plugin.currentLength, 5);
      expect(plugin.isOverCap, isTrue);
    });
  });
}
