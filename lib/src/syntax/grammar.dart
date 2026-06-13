import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../styled_range.dart';

/// One scanning rule within a [Grammar]. Tokens produced are tagged with
/// a [tokenClass] (matching theme keys like `keyword`, `string`, etc.)
/// and a numeric [priority] for overlap resolution.
@immutable
class GrammarRule {
  const GrammarRule({
    required this.pattern,
    required this.tokenClass,
    this.priority = 0,
  });

  /// Pattern to match. Use lookarounds for word boundaries; rules execute
  /// independently and the tokenizer resolves overlaps by priority.
  final RegExp pattern;

  /// Theme key. Should match a key in [SyntaxTheme].
  final String tokenClass;

  /// Higher priority overrides lower priority on the same range.
  final int priority;
}

/// A simple regex-based grammar definition for a language. Grammars ship
/// as JSON asset files (`lib/assets/grammars/<name>.json`) — see
/// [loadBundledGrammars]. The on-disk format is a subset of TextMate's
/// grammar shape (`name`, `aliases`, `patterns: [{match, name, priority}]`)
/// so files can be hand-edited or translated from VS Code grammars
/// without owning a full TextMate engine.
@immutable
class Grammar {
  const Grammar({
    required this.name,
    required this.rules,
    this.aliases = const [],
  });

  /// Canonical language name (e.g. `dart`, `sql`, `python`).
  final String name;

  /// Alternate names that resolve to this grammar (e.g. `js` → `javascript`).
  final List<String> aliases;

  /// The scanning rules, applied independently.
  final List<GrammarRule> rules;

  /// Parse a grammar from its on-disk JSON form.
  ///
  /// Schema:
  /// ```json
  /// {
  ///   "name": "json",
  ///   "aliases": ["jsonc"],
  ///   "patterns": [
  ///     { "match": "\"...\"", "name": "string", "priority": 8 }
  ///   ]
  /// }
  /// ```
  factory Grammar.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw FormatException(
        'Grammar JSON must be an object, got ${decoded.runtimeType}',
      );
    }
    final name = decoded['name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('Grammar JSON missing required "name"');
    }
    final patterns = decoded['patterns'];
    if (patterns is! List) {
      throw const FormatException('Grammar JSON missing "patterns" array');
    }
    final rules = <GrammarRule>[];
    for (final raw in patterns) {
      if (raw is! Map) continue;
      final match = raw['match'];
      final tokenClass = raw['name'];
      if (match is! String || tokenClass is! String) continue;
      final priority = raw['priority'];
      final flagsRaw = raw['flags'];
      rules.add(GrammarRule(
        pattern: _compilePattern(
          match,
          declaredFlags: flagsRaw is String ? flagsRaw : null,
        ),
        tokenClass: tokenClass,
        priority: priority is int ? priority : 0,
      ));
    }
    final aliasesRaw = decoded['aliases'];
    final aliases = aliasesRaw is List
        ? aliasesRaw.whereType<String>().toList(growable: false)
        : const <String>[];
    return Grammar(name: name, rules: rules, aliases: aliases);
  }
}

/// Compile a regex from a pattern string, honouring inline flag prefixes
/// (`(?i)`, `(?m)`, `(?s)`) and an optional explicit `flags` string from
/// the JSON schema (e.g. `"im"`). Dart's [RegExp] doesn't accept inline
/// flag groups, so we extract them here and pass equivalent constructor
/// arguments. Anything Dart doesn't model directly (e.g. `(?x)` extended
/// mode) is dropped silently — the pattern still compiles.
RegExp _compilePattern(String pattern, {String? declaredFlags}) {
  var working = pattern;
  var caseSensitive = true;
  var multiLine = false;
  var dotAll = false;

  // Strip leading inline flag groups: `(?i)`, `(?im)`, `(?-i)`, etc.
  final inlineFlags = RegExp(r'^\(\?([a-zA-Z\-]+)\)');
  while (true) {
    final m = inlineFlags.firstMatch(working);
    if (m == null) break;
    final flags = m.group(1)!;
    for (final ch in flags.split('')) {
      switch (ch) {
        case 'i':
          caseSensitive = false;
        case 'm':
          multiLine = true;
        case 's':
          dotAll = true;
      }
    }
    working = working.substring(m.end);
  }

  // Honour explicit `flags` field if supplied.
  if (declaredFlags != null) {
    for (final ch in declaredFlags.split('')) {
      switch (ch) {
        case 'i':
          caseSensitive = false;
        case 'm':
          multiLine = true;
        case 's':
          dotAll = true;
      }
    }
  }

  return RegExp(
    working,
    caseSensitive: caseSensitive,
    multiLine: multiLine,
    dotAll: dotAll,
  );
}

/// Map of `tokenClass` → [TextStyle].
typedef SyntaxTheme = Map<String, TextStyle>;

/// Apply [grammar] to [text] starting at [offset] (absolute character
/// position in the editor) and return a list of [StyledRange]s.
///
/// Pass [theme] to map [GrammarRule.tokenClass] to an actual [TextStyle].
/// Pass [basePriority] to bias the priority of all emitted ranges.
List<StyledRange> tokenize({
  required String text,
  required Grammar grammar,
  required SyntaxTheme theme,
  int offset = 0,
  int basePriority = 0,
}) {
  final out = <StyledRange>[];
  for (final rule in grammar.rules) {
    final style = theme[rule.tokenClass];
    if (style == null) continue;
    for (final m in rule.pattern.allMatches(text)) {
      if (m.end <= m.start) continue;
      out.add(StyledRange(
        start: offset + m.start,
        end: offset + m.end,
        style: style,
        priority: basePriority + rule.priority,
        data: rule.tokenClass,
      ));
    }
  }
  return out;
}

/// A grammar registry. Use [GrammarRegistry.defaults] for the shared
/// instance every plugin uses by default; call [loadBundledGrammars] at
/// app start to populate it from the package's asset JSON files.
class GrammarRegistry {
  GrammarRegistry();

  final Map<String, Grammar> _grammars = <String, Grammar>{};

  /// Add a grammar to the registry. Looks up by [Grammar.name] and any
  /// [Grammar.aliases].
  void register(Grammar grammar) {
    _grammars[grammar.name.toLowerCase()] = grammar;
    for (final alias in grammar.aliases) {
      _grammars[alias.toLowerCase()] = grammar;
    }
  }

  Grammar? lookup(String? name) {
    if (name == null) return null;
    return _grammars[name.toLowerCase()];
  }

  Iterable<Grammar> get all => _grammars.values.toSet();

  /// Whether at least one grammar has been registered.
  bool get isEmpty => _grammars.isEmpty;

  /// Process-wide registry. Empty until [loadBundledGrammars] (or
  /// equivalent app-level wiring) registers grammars into it.
  static final GrammarRegistry defaults = GrammarRegistry();
}

/// Asset paths of the grammar JSON files shipped with the package.
const List<String> _bundledGrammarAssets = <String>[
  'packages/code_field/assets/grammars/json.json',
  'packages/code_field/assets/grammars/sql.json',
  'packages/code_field/assets/grammars/dart.json',
  'packages/code_field/assets/grammars/markdown.json',
];

/// Load every grammar JSON file shipped with the package and register
/// it into [registry] (defaulting to [GrammarRegistry.defaults]).
///
/// Call this once at app start (e.g. in `main()` before `runApp`). Idempotent —
/// re-registering the same grammar simply overwrites the previous entry.
///
/// Works on every platform that supports [rootBundle] (web, IO, all of
/// Flutter's targets). There is no synchronous fallback — until the
/// future completes, [SyntaxHighlightPlugin] decorates nothing.
Future<void> loadBundledGrammars([GrammarRegistry? registry]) async {
  final target = registry ?? GrammarRegistry.defaults;
  for (final asset in _bundledGrammarAssets) {
    final source = await rootBundle.loadString(asset);
    target.register(Grammar.fromJsonString(source));
  }
}

/// Identifiers of the grammars bundled with the package. These are the
/// canonical names accepted by [GrammarRegistry.lookup] once
/// [loadBundledGrammars] has run.
class SyntaxLanguages {
  SyntaxLanguages._();

  static const String json = 'json';
  static const String sql = 'sql';
  static const String dart = 'dart';
  static const String markdown = 'markdown';
}
