// Contract: SyntaxHighlightPlugin reads grammars from the shared
// registry. Bundled grammars (dart, sql, json, markdown) load from asset
// JSON files via loadBundledGrammars() — call this once per test run.
// Custom grammars register directly (no asset needed).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_field/code_field.dart';

DecorationContext _ctx(String text) => DecorationContext(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
      composing: TextRange.empty,
      hasFocus: false,
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadBundledGrammars();
  });

  group('SyntaxHighlightPlugin', () {
    test('produces ranges for Dart source', () {
      final plugin = SyntaxHighlightPlugin(language: SyntaxLanguages.dart);
      final result = plugin.decorate(_ctx(
        'class Foo { void bar() {} }',
      ));
      expect(result.ranges, isNotEmpty);
    });

    test('produces ranges for SQL', () {
      final plugin = SyntaxHighlightPlugin(language: SyntaxLanguages.sql);
      final result = plugin.decorate(_ctx('SELECT * FROM users;'));
      expect(result.ranges, isNotEmpty);
    });

    test('produces ranges for JSON', () {
      final plugin = SyntaxHighlightPlugin(language: SyntaxLanguages.json);
      final result = plugin.decorate(_ctx('{"k":"v","n":1,"b":true}'));
      expect(result.ranges, isNotEmpty);
    });

    test('returns empty when no language and no auto detection', () {
      final plugin = SyntaxHighlightPlugin();
      expect(plugin.decorate(_ctx('int x = 1;')).ranges, isEmpty);
    });

    test('changing language re-emits', () {
      final plugin = SyntaxHighlightPlugin(language: SyntaxLanguages.dart);
      final first = plugin.decorate(_ctx('var x = 1;')).ranges;
      plugin.language = SyntaxLanguages.sql;
      final second = plugin.decorate(_ctx('SELECT 1')).ranges;
      expect(first, isNotEmpty);
      expect(second, isNotEmpty);
    });

    test('handles empty text gracefully', () {
      final plugin = SyntaxHighlightPlugin(language: SyntaxLanguages.dart);
      expect(plugin.decorate(_ctx('')).ranges, isEmpty);
    });

    test('priority is preserved on emitted ranges', () {
      final plugin = SyntaxHighlightPlugin(
        language: SyntaxLanguages.dart,
        priority: 42,
      );
      final result = plugin.decorate(_ctx('int x = 1;'));
      expect(result.ranges.first.priority, 42);
    });

    test('custom grammar registration resolves by name and alias', () {
      final registry = GrammarRegistry();
      registry.register(Grammar(
        name: 'mylang',
        aliases: const ['mln'],
        rules: [
          GrammarRule(
            pattern: RegExp(r'\bfoo\b'),
            tokenClass: 'keyword',
          ),
        ],
      ));
      const theme = <String, TextStyle>{
        'keyword': TextStyle(color: Color(0xFF112233)),
      };
      final byName = SyntaxHighlightPlugin(
        language: 'mylang',
        theme: theme,
        registry: registry,
      );
      final byAlias = SyntaxHighlightPlugin(
        language: 'mln',
        theme: theme,
        registry: registry,
      );
      expect(byName.decorate(_ctx('foo bar')).ranges, hasLength(1));
      expect(byAlias.decorate(_ctx('foo bar')).ranges, hasLength(1));
    });

    test('unknown language returns no ranges', () {
      final plugin = SyntaxHighlightPlugin(language: 'not-a-language');
      expect(plugin.decorate(_ctx('hello')).ranges, isEmpty);
    });

    test('Grammar.fromJsonString parses the schema', () {
      const json = '''
{
  "name": "demo",
  "aliases": ["dm"],
  "patterns": [
    { "match": "\\\\bfoo\\\\b", "name": "keyword", "priority": 5 },
    { "match": "\\\\d+", "name": "number" }
  ]
}
''';
      final grammar = Grammar.fromJsonString(json);
      expect(grammar.name, 'demo');
      expect(grammar.aliases, ['dm']);
      expect(grammar.rules, hasLength(2));
      expect(grammar.rules.first.tokenClass, 'keyword');
      expect(grammar.rules.first.priority, 5);
    });
  });
}
