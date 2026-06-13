import 'package:flutter/widgets.dart';

/// One selectable entry in a [DropdownOptionsController].
///
/// The package never renders [label] itself — it's only a hint for default
/// option builders. The host always supplies an `optionBuilder` to draw
/// each row, so this class stays framework-neutral.
@immutable
class DropdownOption<T> {
  const DropdownOption({
    required this.value,
    this.label,
    this.enabled = true,
    this.data,
  });

  /// Stable identity for the option. Comparisons use `==`, so prefer
  /// value-type identities (strings, ints, enums) or types with proper
  /// equality.
  final T value;

  /// Optional human label. Hosts that don't supply an `optionBuilder` can
  /// fall back to this, but the package itself never renders it.
  final String? label;

  /// When `false`, the row is rendered but not selectable. Hosts decide
  /// the visual treatment.
  final bool enabled;

  /// Arbitrary payload the host can attach (icon spec, group, hint, …).
  final Object? data;
}

/// Controller for the optional dropdown attached to an
/// `InteractiveTextField`. Holds the option list, the current selection,
/// and an open/closed state. Notifies listeners on any change so the
/// field rebuilds its overlay.
///
/// The dropdown is fully programmatic: a host can pair this with a
/// trailing button, a leading chevron, a keyboard shortcut, or open it
/// from any other widget. The field has no built-in trigger icon.
class DropdownOptionsController<T> extends ChangeNotifier {
  DropdownOptionsController({
    List<DropdownOption<T>> options = const [],
    T? selectedValue,
    bool isOpen = false,
    this.closeOnSelect = true,
  })  : _options = List.of(options),
        _selected = selectedValue,
        _isOpen = isOpen;

  final List<DropdownOption<T>> _options;
  T? _selected;
  bool _isOpen;

  /// When `true` (default), [select] also closes the dropdown.
  final bool closeOnSelect;

  /// Read-only view of the current options.
  List<DropdownOption<T>> get options => List.unmodifiable(_options);

  set options(List<DropdownOption<T>> value) {
    _options
      ..clear()
      ..addAll(value);
    notifyListeners();
  }

  /// Currently selected value, or `null` if nothing is selected.
  T? get selectedValue => _selected;

  set selectedValue(T? value) {
    if (_selected == value) return;
    _selected = value;
    notifyListeners();
  }

  /// The option whose `value == selectedValue`, or `null` if none.
  DropdownOption<T>? get selectedOption {
    for (final o in _options) {
      if (o.value == _selected) return o;
    }
    return null;
  }

  /// Whether the dropdown overlay is currently open.
  bool get isOpen => _isOpen;

  void open() {
    if (_isOpen) return;
    _isOpen = true;
    notifyListeners();
  }

  void close() {
    if (!_isOpen) return;
    _isOpen = false;
    notifyListeners();
  }

  void toggle() {
    _isOpen = !_isOpen;
    notifyListeners();
  }

  /// Programmatically select [value]. If [closeOnSelect] is true (default),
  /// also closes the dropdown. Pass `closeAfter: false` to override per-call.
  void select(T value, {bool? closeAfter}) {
    final shouldClose = closeAfter ?? closeOnSelect;
    final selectionChanged = _selected != value;
    final openChanged = shouldClose && _isOpen;
    if (!selectionChanged && !openChanged) return;
    _selected = value;
    if (shouldClose) _isOpen = false;
    notifyListeners();
  }

  /// Clear the current selection without changing open state.
  void clearSelection() {
    if (_selected == null) return;
    _selected = null;
    notifyListeners();
  }
}

/// Builds the row widget for a single option inside the dropdown menu.
typedef DropdownOptionBuilder<T> = Widget Function(
  BuildContext context,
  DropdownOption<T> option,
  bool selected,
);

/// Builds the menu chrome (background, border, scroll affordances). The
/// [rows] child is the assembled column of option widgets — wrap it in
/// whatever decoration the host wants.
typedef DropdownMenuChromeBuilder = Widget Function(
  BuildContext context,
  Widget rows,
);

/// How the dropdown menu attaches to the field horizontally.
enum DropdownMenuAlignment {
  /// Left edge of the menu aligns with the field's left edge.
  start,

  /// Right edge of the menu aligns with the field's right edge.
  end,

  /// Menu is centered under the field.
  center,
}
