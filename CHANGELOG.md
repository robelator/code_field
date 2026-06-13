## 0.1.3

### Form-field parity

* **`ValidationPlugin.isValidatingListenable`** flips while an async
  validator is awaiting and back when it settles, so hosts can show a
  spinner or disable submit during the await. `clearError()` cancels any
  in-flight run and resets the spinner; late results from cancelled runs
  are dropped at the post-await guard.
* **More common validators.** `CommonValidators.numeric(allowDecimals,
  allowNegative)`, `CommonValidators.inRange(min, max, inclusive)`,
  `CommonValidators.equals(value)`, `CommonValidators.confirmMatches(
  () => other.text)` (reads the "other" value at validation time, so
  confirm-password works without a separate plumbing layer).
* **`InteractiveTextField.hintWidget`** escape hatch for icon + text
  hints, gradient hints, or any custom placeholder. Takes precedence over
  the string-form `hint`; wrapped in `IgnorePointer` so it never steals
  taps from the editor.
* **`MaxLengthPlugin.isOverCap`** distinguishes "at the cap" from
  "exceeded the cap" — only ever true when `enforce: false`, so a
  "warn-but-don't-block" UI can colour the counter differently in each
  state.

### Polish and flexibility (audit pass 3)

* **`ObscureTextToggle` now accepts a bare `ValueNotifier<bool>`.** The
  `controller:` named param is renamed to `notifier:` and typed
  `ValueNotifier<bool>`, so the widget works with any boolean source
  (a settings store, a focus listener, a parent's notifier) — not only
  the package's [ObscureTextController]. The controller is still a
  convenient subclass for the common case but no longer a coupling.
* **`InteractiveTextField.hint` honours ambient `Directionality`.** When
  `textDirection` is null, the hint resolves alignment and the underlying
  `Text.textDirection` from `Directionality.maybeOf(context)`, so RTL
  contexts route `TextAlign.start` to topRight without the host needing
  to plumb `textDirection` everywhere.
* **`InteractiveTextField.hintWidget` no longer wraps in `Positioned.fill`.**
  A custom hint widget renders at its natural size and aligns to the
  Stack's default (topStart). Hosts that want full-area coverage wrap
  with `Align` / `Center` / `Positioned` themselves — the field stops
  forcing a layout decision on every caller.
* **`MaxLengthPlugin.currentLengthListenable` doc clarifies dedup
  behaviour.** Listeners fire when the *length* changes, not on every
  keystroke (replacing `'abc'` with `'xyz'` won't notify).
* **`ObscureTextController.reveal/obscure` docs use generic verbs.**
  Specific examples ("read-only view", "paranoid UX") removed; the
  methods just describe what they do.

### Robustness and versatility (audit pass 2)

* **`ValidationPlugin` never throws into the typing zone.** A validator
  that throws (sync or async) is caught and surfaced as the error
  message — `'Validation failed'` by default, or whatever the new
  `onError: (error, stackTrace) → String?` hook returns. `onError`
  returning `null` clears the error (network blip → recover silently).
* **`MaxLengthPlugin` is surrogate-pair safe.** The clamp backs off one
  UTF-16 code unit when the cut would land inside a high/low surrogate
  pair, so emoji are never split into invalid UTF-16. Docstring now
  refers to "Flutter's length-limiting input formatter" instead of the
  Material-specific `TextField.maxLength`.
* **`MaxLengthPlugin` clamps initial text on attach.** A controller
  constructed with text longer than the cap is shortened immediately
  when the plugin attaches, so the plugin's contract holds from t=0
  instead of "only after the first edit".
* **`ObscureTextToggle` always provides a `Semantics(button, toggled)`
  wrapper.** Previously the wrapper only appeared when a tooltip was
  supplied; the new wrapper announces the toggle state to screen readers
  whether tooltips are set or not. Tooltip becomes the `label` when
  provided.
* **`ObscureTextController` docstring no longer names a specific icon
  pack.** The example uses a generic `YourIcon(...)` placeholder and
  explicitly states the host plugs in whatever icon family they use.

### Defaults and i18n

* **Core `errorTextStyle` default no longer hardcodes a font size.** Just
  `color: red`; size / family / weight inherit from the surrounding
  `DefaultTextStyle`. The Material adapter still resolves
  `theme.textTheme.bodySmall` + `theme.colorScheme.error`; the Cupertino
  adapter still resolves `CupertinoColors.systemRed` at 13pt.
* **`CommonValidators` i18n contract documented.** Every user-facing
  default message is a parameter, so apps localize by passing translated
  strings at the call site. The validators themselves never read locale
  state, keeping them safe to construct outside the widget tree.

### Original additions (form-field parity)

* **`ValidationPlugin` + `CommonValidators`.** Live validation as a plugin:
  set `validate:` to any sync/async `(String) → String?`, choose a
  `ValidationTrigger` (`onChange`, `onChangeDebounced` (default), `manual`),
  and read the error via `errorListenable` / `error` / `isValid`. Async
  generations are guarded so a stale slow validator can't clobber a fresh
  one. `CommonValidators.{nonEmpty, email, password, matches, minLength,
  maxLength, phoneE164, url, compose}` cover the standard form fields out
  of the box.
* **`MaxLengthPlugin`.** Clamps the controller via `transformValue` (so
  paste / IME / programmatic writes are all capped) and exposes
  `currentLengthListenable` for live counters. Defaults to enforce; set
  `enforce: false` for "track but don't block" UX.
* **`ObscureTextController` + `ObscureTextToggle`.** `ValueNotifier<bool>`
  driving the field's obscure state, plus a thin builder widget for the
  trailing eye icon — host supplies any icon pack (Material, Cupertino,
  Phosphor, custom) via `iconBuilder`. Wires the password-show/hide
  pattern in one line.

### Field surface

* **New `InteractiveTextField` parameters** (forwarded by both adapters):
  `inputFormatters`, `autofillHints`, `obscuringCharacter`,
  `restorationId`, `obscureTextNotifier`, `hint` + `hintStyle`,
  `errorText` + `errorTextStyle` + `errorTextPadding`. The hint is
  painted inside the editor when empty (honours `textAlign` /
  `textDirection`); the error text is rendered in a `Column` below the
  field (outside the dropdown anchor so dropdown overlays still align).
* `MaterialInteractiveTextField` resolves default `hintStyle` /
  `errorTextStyle` from `ThemeData`; `CupertinoInteractiveTextField`
  resolves them from `CupertinoColors`.

### Bug fixes

* `InteractiveTextController._previousValue` is now initialised to the
  post-super value, so plugins see a real `onTextChanged` when a
  controller constructed with `text: '…'` is later cleared (previously
  the listener compared the field-default `empty` to the post-clear
  `empty` and silently dropped the change).

## 0.1.2

### Performance

* `MarkdownPlugin.decorate` no longer re-runs the `_boldItalic` /
  `_bold` regex once per other-emphasis match. Match lists are now
  hoisted once and a linear containment check replaces the previous
  O(N×M) `_overlapsRange`.

### Bulletproofness

* `InteractiveTextFieldState._handleFocusChange` now guards `setState`
  with `mounted` — a focus listener could fire between `dispose`
  removing the listener and Flutter dropping the pending notification.
* `TriggerPlugin` now throws `ArgumentError` instead of `assert`ing when
  given a non-single-character trigger, so the contract holds in
  release builds.

### Versatility

* `MentionPlugin` query characters now accept any Unicode letter / digit
  / underscore (`\p{L}\p{N}_`) instead of ASCII-only — handles in
  non-Latin scripts (CJK, Cyrillic, Arabic, …) now work out of the box.
* `InteractiveTextField` gained three optional pass-throughs:
  `mouseCursor` (defaults to `SystemMouseCursors.text`),
  `cursorOpacityAnimates`, and `forcePressEnabled` (default `true` to
  preserve previous behavior). `MaterialInteractiveTextField` and
  `CupertinoInteractiveTextField` forward all three; Cupertino defaults
  `cursorOpacityAnimates: true` to match native iOS.

## 0.1.1

* **New theme adapters.** `MaterialInteractiveTextField` (import
  `package:interactive_text_field/material.dart`) and
  `CupertinoInteractiveTextField` (import
  `package:interactive_text_field/cupertino.dart`) resolve cursor /
  selection / text style / context menu / selection handles from the
  ambient `ThemeData` or `CupertinoThemeData`. The core library remains
  Material/Cupertino-free; the guard test (`no_material_test.dart`) now
  whitelists the two adapter source files.
* **EffectsPlugin per-range animation.** Pattern matches now animate via
  paint-only properties (color alpha, shadow alpha/blur/offset) — never
  `fontSize`/`fontWeight`/`letterSpacing`, so the surrounding line
  doesn't reflow during animation. New `PatternEffect.appearDuration`
  controls the fade-in; new `PulseEffect` (`colorMin`/`colorMax`,
  `shadowOpacityMin`/`shadowOpacityMax`) drives optional continuous
  pulses. While any range is animating, the plugin ticks itself at
  ~60 fps via a `Timer` and stops when all ranges settle.
* **`Effects.iMessageScale`** rewritten as a 4-tier step function
  (huge / large / medium / normal) so the field's `TweenAnimationBuilder`
  actually animates at each crossing instead of per-character smoothing.
* **`Effects` preset signature changes** — `shouting` / `emojiPop` /
  `numbers` now take optional `appearDuration` + `pulse`. The matched
  style no longer overrides `fontSize` (avoiding the "whole sentence
  wiggles" issue).
* **`InteractiveTextField` animation defaults** — `baseStyleAnimationCurve`
  is now `Curves.easeOutCubic` (was `easeOutBack`, which overshoots) and
  `baseStyleAnimationDuration` is now `220ms` (was `260ms`).

### Bug fixes

* `MarkdownPlugin` — unclosed fenced code blocks now include their final
  character. Previously, when a fence block ended at end-of-text without
  a separator newline (e.g. ``` ```\nbody``` ```), the body's last
  character was dropped.
* `CompletionPlugin._request` and `TriggerPlugin._resolve` now check
  `isAttached` after every `await` and bump their generation counter on
  `onDetach`, so a controller disposed mid-request no longer throws an
  unhandled exception via the now-null `PluginContext`.

## 0.1.0

Initial release.

* `InteractiveTextField` widget built on Flutter's `EditableText` — no
  Material or Cupertino dependency.
* `InteractiveTextController` with plugin registry and range-merge span
  composition (priority-based, order-independent).
* `InteractiveTextPlugin` base class with `decorate`, `onTextChanged`,
  `onSelectionChanged`, `transformValue`, `onKeyEvent`, `buildOverlay`,
  and `overrideBaseStyle` hooks.
* Plugins:
  * `RegexHighlightPlugin` with `CommonRegexRules` (URL, email, hashtag,
    mention).
  * `SyntaxHighlightPlugin` with 13 hand-tuned built-in grammars
    (Dart, JavaScript, TypeScript, Python, Rust, Go, SQL, HTML, CSS,
    JSON, YAML, Bash, Markdown) and `githubLight` / `vsCodeDark`
    themes. Extensible via `GrammarRegistry.register`.
  * `MarkdownPlugin` for inline bold/italic/code/strike/link/heading/
    blockquote/list styling with dimmed delimiters.
  * `TriggerPlugin<T>` base for `/` and `@` style commands, with popup
    overlay, keyboard navigation, and default-substitute behavior.
  * `SlashCommandPlugin` and `MentionPlugin` as drop-in subclasses.
  * `CompletionPlugin` with `CompletionProvider` interface (sync, async,
    or composite), inline ghost-text rendering, Tab-to-accept.
  * `EffectsPlugin` with iMessage-style scale resolver, ALL-CAPS
    detection, emoji pop, and number tinting presets.
* `InteractiveTextField` animates base-style transitions when plugins
  change `overrideBaseStyle`.
* Test suite covering the plugin pipeline, individual plugins, the
  controller lifecycle, and a guard against accidental Material/Cupertino
  imports in `lib/`.
* Example app with one screen per feature.
