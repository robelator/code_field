import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'controller.dart';
import 'dropdown.dart';

/// A framework-agnostic interactive text field.
///
/// Wraps Flutter's [EditableText] without any Material or Cupertino
/// dependency. Behavior (syntax highlighting, slash commands, completion,
/// markdown styling, …) is contributed by [InteractiveTextPlugin]s
/// attached to the [InteractiveTextController].
///
/// Style this widget by wrapping it in a [DecoratedBox], [Container],
/// or any other decoration widget — the field itself only renders text.
///
/// ### Layout slots
///
/// Optional [leading] and [trailing] widgets flank the editor inside the
/// field's decoration. They're laid out in a [Row] with the editor as the
/// flexible centre. Use them for icon buttons, dropdown triggers, clear
/// affordances, status badges — anything the host wants to glue to the
/// field without nesting another container.
///
/// ### Dropdown
///
/// Supply [dropdownOptionsController] (and [dropdownOptionBuilder]) to
/// turn the field into a host for an enum-style picker. The dropdown is
/// fully programmatic — the host opens it from any widget (commonly a
/// [trailing] icon button). The field renders nothing on top of the text
/// until [DropdownOptionsController.isOpen] is `true`, so picker-mode
/// fields can still freely behave as text inputs.
class InteractiveTextField extends StatefulWidget {
  const InteractiveTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.style,
    this.textAlign = TextAlign.start,
    this.textDirection,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.readOnly = false,
    this.enabled = true,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.keyboardType,
    this.textInputAction,
    this.cursorColor = const Color(0xFF000000),
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.backgroundCursorColor = const Color(0xFF666666),
    this.selectionColor,
    this.selectionControls,
    this.showCursor,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.scrollPadding = const EdgeInsets.all(20),
    this.enableInteractiveSelection = true,
    this.enableSuggestions = true,
    this.autocorrect = true,
    this.smartDashesType,
    this.smartQuotesType,
    this.contextMenuBuilder,
    this.scrollController,
    this.scrollPhysics,
    this.strutStyle,
    this.textHeightBehavior,
    this.textWidthBasis = TextWidthBasis.parent,
    this.decoration,
    this.padding = EdgeInsets.zero,
    this.locale,
    this.baseStyleAnimationDuration = const Duration(milliseconds: 220),
    this.baseStyleAnimationCurve = Curves.easeOutCubic,
    this.mouseCursor,
    this.cursorOpacityAnimates = false,
    this.forcePressEnabled = true,
    this.leading,
    this.trailing,
    this.slotSpacing = 6.0,
    this.dropdownOptionsController,
    this.dropdownOptionBuilder,
    this.dropdownMenuChromeBuilder,
    this.dropdownMenuAlignment = DropdownMenuAlignment.start,
    this.dropdownMaxHeight = 240.0,
    this.dropdownMenuWidth,
    this.dropdownOffset = const Offset(0, 4),
    this.dropdownDismissOnTapOutside = true,
    this.inputFormatters,
    this.autofillHints,
    this.obscuringCharacter = '•',
    this.restorationId,
    this.obscureTextNotifier,
    this.hint,
    this.hintStyle,
    this.hintWidget,
    this.errorText,
    this.errorTextStyle,
    this.errorTextPadding = const EdgeInsets.only(top: 6.0),
  });

  final InteractiveTextController controller;
  final FocusNode? focusNode;
  final TextStyle? style;
  final TextAlign textAlign;
  final TextDirection? textDirection;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final bool readOnly;
  final bool enabled;
  final bool obscureText;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Color cursorColor;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final Color backgroundCursorColor;
  final Color? selectionColor;
  final TextSelectionControls? selectionControls;
  final bool? showCursor;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final GestureTapCallback? onTap;
  final EdgeInsets scrollPadding;
  final bool enableInteractiveSelection;
  final bool enableSuggestions;
  final bool autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final EditableTextContextMenuBuilder? contextMenuBuilder;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;
  final StrutStyle? strutStyle;
  final TextHeightBehavior? textHeightBehavior;
  final TextWidthBasis textWidthBasis;
  final Decoration? decoration;
  final EdgeInsetsGeometry padding;
  final Locale? locale;

  /// How long to animate transitions of the field's base [TextStyle]
  /// when plugins change [overrideBaseStyle].
  final Duration baseStyleAnimationDuration;

  /// Curve for the base-style animation.
  final Curve baseStyleAnimationCurve;

  /// Optional mouse cursor for the text region. When null the editor
  /// uses the platform's default text cursor.
  final MouseCursor? mouseCursor;

  /// Whether the cursor blinks via an opacity animation. Off by default
  /// to keep behavior identical to previous releases.
  final bool cursorOpacityAnimates;

  /// Whether the field reacts to force-press gestures (iOS/iPadOS).
  final bool forcePressEnabled;

  /// Widget placed before the editor inside the field row. Common uses:
  /// icon, prefix label, dropdown trigger. The host owns its sizing and
  /// behaviour — this slot is decoration-free.
  final Widget? leading;

  /// Widget placed after the editor inside the field row. Common uses:
  /// clear button, dropdown trigger, status indicator.
  final Widget? trailing;

  /// Horizontal spacing between [leading]/[trailing] and the editor.
  /// Ignored when both slots are null.
  final double slotSpacing;

  /// Optional controller binding the field to a dropdown of typed options
  /// (think enum picker). When the controller's `isOpen` toggles to true,
  /// the field renders an overlay anchored beneath itself.
  final DropdownOptionsController? dropdownOptionsController;

  /// Required when [dropdownOptionsController] is set. Builds each row of
  /// the dropdown menu. Receives whether the row is currently the
  /// `selectedValue`. The host owns every visual choice — there are no
  /// icons, colors, or paddings baked in.
  final DropdownOptionBuilder? dropdownOptionBuilder;

  /// Optional menu chrome (background, border, shadow, scroll affordances).
  /// Defaults to a neutral container constrained by [dropdownMaxHeight].
  /// Pass your own to fully restyle the menu surface.
  final DropdownMenuChromeBuilder? dropdownMenuChromeBuilder;

  /// Horizontal anchor of the dropdown menu relative to the field.
  final DropdownMenuAlignment dropdownMenuAlignment;

  /// Maximum height of the default menu chrome. Ignored when a custom
  /// [dropdownMenuChromeBuilder] is supplied (the host sizes its own
  /// chrome).
  final double dropdownMaxHeight;

  /// Fixed width for the dropdown menu. When null, the menu matches the
  /// field's measured width.
  final double? dropdownMenuWidth;

  /// Pixel offset applied to the menu's anchor point. Defaults to a 4px
  /// gap below the field. Pass a negative `dy` to open above instead.
  final Offset dropdownOffset;

  /// Whether tapping outside the field or menu closes the dropdown.
  final bool dropdownDismissOnTapOutside;

  /// Optional text-input formatters applied to the editor before its
  /// [TextEditingValue] commits. Use for input masks (uppercase promo codes,
  /// digit-only PINs, length caps). See [TextInputFormatter].
  final List<TextInputFormatter>? inputFormatters;

  /// Autofill semantics for password managers and platform credentials.
  /// Set to `[AutofillHints.email]` for email fields, `[AutofillHints.password]`
  /// or `[AutofillHints.newPassword]` for password fields.
  ///
  /// For multi-field credential flows (email + password as one set), wrap
  /// both fields in a single [AutofillGroup] at the host level so the
  /// platform treats them as one credential.
  final Iterable<String>? autofillHints;

  /// Character substituted for each code unit when [obscureText] is true.
  /// Defaults to a bullet (`•`).
  final String obscuringCharacter;

  /// Restoration ID. When non-null the editor participates in state
  /// restoration (cursor / selection / scroll).
  final String? restorationId;

  /// When non-null, overrides the static [obscureText] flag and the field
  /// tracks the notifier's value. Pairs with [ObscureTextController] +
  /// [ObscureTextToggle] for one-line eye-icon password fields.
  final ValueListenable<bool>? obscureTextNotifier;

  /// Placeholder text painted inside the editor when the controller's text
  /// is empty. Honours [textAlign] and [textDirection].
  final String? hint;

  /// Style for [hint]. Defaults to [style] at 50% opacity.
  final TextStyle? hintStyle;

  /// Full-control placeholder widget painted inside the editor when the
  /// controller's text is empty. Takes precedence over [hint] / [hintStyle]
  /// when non-null. Use for icon + text hints, gradient hints, custom
  /// alignment, anything beyond a styled string. The widget is wrapped in
  /// [IgnorePointer] so it never steals taps from the editor.
  final Widget? hintWidget;

  /// Error message rendered below the editor. When non-null the field lays
  /// itself out as `Column(child: editor, child: errorText)`. Pair with
  /// [ValidationPlugin] (wrap the field in a [ListenableBuilder] over the
  /// plugin's `errorListenable`) for live validation.
  final String? errorText;

  /// Style for [errorText]. The core default is just `color: red`; size,
  /// family, and weight inherit from the surrounding [DefaultTextStyle].
  /// `MaterialInteractiveTextField` overrides with `theme.textTheme.bodySmall`
  /// + `theme.colorScheme.error`; `CupertinoInteractiveTextField` overrides
  /// with [CupertinoColors.systemRed] at 13pt.
  final TextStyle? errorTextStyle;

  /// Padding between the editor and the error text.
  final EdgeInsetsGeometry errorTextPadding;

  @override
  State<InteractiveTextField> createState() => InteractiveTextFieldState();
}

class InteractiveTextFieldState extends State<InteractiveTextField>
    implements TextSelectionGestureDetectorBuilderDelegate {
  final GlobalKey<EditableTextState> _editableTextKey =
      GlobalKey<EditableTextState>();
  FocusNode? _internalFocusNode;
  bool _hasFocus = false;
  late final TextSelectionGestureDetectorBuilder _selectionGestureDetectorBuilder;

  final LayerLink _dropdownLink = LayerLink();
  final OverlayPortalController _dropdownPortalController =
      OverlayPortalController();
  double _measuredWidth = 0;

  @override
  GlobalKey<EditableTextState> get editableTextKey => _editableTextKey;

  @override
  bool get forcePressEnabled => widget.forcePressEnabled;

  @override
  bool get selectionEnabled =>
      widget.enableInteractiveSelection && !widget.readOnly && widget.enabled;

  EditableTextState? get editableTextState => _editableTextKey.currentState;

  /// Caret rectangle in the editor's local coordinate system, or null if
  /// no caret is currently positioned.
  Rect? caretRectForSelection() {
    final state = _editableTextKey.currentState;
    if (state == null) return null;
    final renderEditable = state.renderEditable;
    final selection = widget.controller.value.selection;
    if (!selection.isValid) return null;
    return renderEditable.getLocalRectForCaret(selection.extent);
  }

  RenderEditable? get renderEditable =>
      _editableTextKey.currentState?.renderEditable;

  FocusNode get effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _selectionGestureDetectorBuilder =
        TextSelectionGestureDetectorBuilder(delegate: this);
    effectiveFocusNode.addListener(_handleFocusChange);
    widget.controller.attachCaretRectProvider(caretRectForSelection);
    widget.dropdownOptionsController?.addListener(_handleDropdownChange);
    widget.obscureTextNotifier?.addListener(_handleObscureChange);
    _syncDropdownPortal();
  }

  @override
  void didUpdateWidget(covariant InteractiveTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _internalFocusNode?.removeListener(_handleFocusChange);
      effectiveFocusNode.addListener(_handleFocusChange);
    }
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.detachCaretRectProvider();
      widget.controller.attachCaretRectProvider(caretRectForSelection);
    }
    if (widget.dropdownOptionsController != oldWidget.dropdownOptionsController) {
      oldWidget.dropdownOptionsController?.removeListener(_handleDropdownChange);
      widget.dropdownOptionsController?.addListener(_handleDropdownChange);
      _syncDropdownPortal();
    }
    if (widget.obscureTextNotifier != oldWidget.obscureTextNotifier) {
      oldWidget.obscureTextNotifier?.removeListener(_handleObscureChange);
      widget.obscureTextNotifier?.addListener(_handleObscureChange);
    }
  }

  void _handleObscureChange() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleFocusChange() {
    // Focus listeners can fire after `dispose` removed us but before the
    // pending notification was dropped — guard against the post-dispose
    // `setState` throw.
    if (!mounted) return;
    final has = effectiveFocusNode.hasFocus;
    if (has != _hasFocus) {
      setState(() => _hasFocus = has);
    }
  }

  void _handleDropdownChange() {
    if (!mounted) return;
    _syncDropdownPortal();
    setState(() {});
  }

  void _syncDropdownPortal() {
    final ctrl = widget.dropdownOptionsController;
    if (ctrl == null) {
      if (_dropdownPortalController.isShowing) {
        _dropdownPortalController.hide();
      }
      return;
    }
    if (ctrl.isOpen && !_dropdownPortalController.isShowing) {
      _dropdownPortalController.show();
    } else if (!ctrl.isOpen && _dropdownPortalController.isShowing) {
      _dropdownPortalController.hide();
    }
  }

  @override
  void dispose() {
    widget.obscureTextNotifier?.removeListener(_handleObscureChange);
    widget.dropdownOptionsController?.removeListener(_handleDropdownChange);
    widget.controller.detachCaretRectProvider();
    effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  bool get _effectiveObscure =>
      widget.obscureTextNotifier?.value ?? widget.obscureText;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    return widget.controller.dispatchKeyEvent(event);
  }

  @override
  Widget build(BuildContext context) {
    final defaultStyle = widget.style ??
        const TextStyle(fontSize: 16, color: Color(0xFF000000));
    final effectiveSelectionColor =
        widget.selectionColor ?? const Color(0x4D2196F3);

    final tapHandler = AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        var resolvedStyle = defaultStyle;
        for (final p in widget.controller.plugins) {
          final override = p.overrideBaseStyle(
            widget.controller.text,
            resolvedStyle,
          );
          if (override != null) {
            resolvedStyle = resolvedStyle.merge(override);
          }
        }
        final overlays = widget.controller.buildOverlays(context);

        return TweenAnimationBuilder<TextStyle>(
          tween: TextStyleTween(end: resolvedStyle),
          duration: widget.baseStyleAnimationDuration,
          curve: widget.baseStyleAnimationCurve,
          builder: (context, animatedStyle, _) {
            final obscure = _effectiveObscure;
            final editable = RepaintBoundary(
              child: EditableText(
                key: _editableTextKey,
                controller: widget.controller,
                focusNode: effectiveFocusNode,
                readOnly: widget.readOnly || !widget.enabled,
                obscureText: obscure,
                obscuringCharacter: widget.obscuringCharacter,
                autocorrect: widget.autocorrect,
                enableSuggestions: widget.enableSuggestions,
                smartDashesType: widget.smartDashesType ??
                    (obscure
                        ? SmartDashesType.disabled
                        : SmartDashesType.enabled),
                smartQuotesType: widget.smartQuotesType ??
                    (obscure
                        ? SmartQuotesType.disabled
                        : SmartQuotesType.enabled),
                style: animatedStyle,
                strutStyle: widget.strutStyle,
                cursorColor: widget.cursorColor,
                backgroundCursorColor: widget.backgroundCursorColor,
                cursorWidth: widget.cursorWidth,
                cursorHeight: widget.cursorHeight,
                cursorRadius: widget.cursorRadius,
                selectionColor: _hasFocus ? effectiveSelectionColor : null,
                selectionControls: widget.selectionControls,
                showCursor: widget.showCursor,
                textAlign: widget.textAlign,
                textDirection: widget.textDirection,
                textCapitalization: widget.textCapitalization,
                autofocus: widget.autofocus,
                maxLines: widget.maxLines,
                minLines: widget.minLines,
                expands: widget.expands,
                keyboardType: widget.keyboardType ??
                    (widget.maxLines == 1
                        ? TextInputType.text
                        : TextInputType.multiline),
                textInputAction: widget.textInputAction,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                onEditingComplete: widget.onEditingComplete,
                onTapOutside: _handleEditorTapOutside,
                scrollPadding: widget.scrollPadding,
                enableInteractiveSelection: widget.enableInteractiveSelection,
                contextMenuBuilder: widget.contextMenuBuilder ??
                    _defaultContextMenuBuilder,
                scrollController: widget.scrollController,
                scrollPhysics: widget.scrollPhysics,
                textHeightBehavior: widget.textHeightBehavior,
                textWidthBasis: widget.textWidthBasis,
                locale: widget.locale,
                rendererIgnoresPointer: true,
                paintCursorAboveText: true,
                cursorOpacityAnimates: widget.cursorOpacityAnimates,
                mouseCursor: widget.mouseCursor ?? SystemMouseCursors.text,
                inputFormatters: widget.inputFormatters,
                autofillHints: widget.autofillHints,
                restorationId: widget.restorationId,
              ),
            );

            Widget? hintLayer;
            if (widget.controller.text.isEmpty) {
              if (widget.hintWidget != null) {
                // Wrap in `Positioned(left: 0, top: 0)` so the widget keeps
                // its natural size but doesn't contribute to the Stack's
                // intrinsic size — a tall custom hint widget would
                // otherwise grow the field's vertical extent past the
                // editor's own height. The host wraps in Align / Padding
                // / Positioned themselves for non-default placement.
                hintLayer = Positioned(
                  left: 0,
                  top: 0,
                  child: IgnorePointer(child: widget.hintWidget!),
                );
              } else if (widget.hint != null) {
                final hintStyle = widget.hintStyle ??
                    resolvedStyle.copyWith(
                      color: (resolvedStyle.color ?? const Color(0xFF000000))
                          .withValues(alpha: 0.5),
                    );
                final resolvedDirection = widget.textDirection ??
                    Directionality.maybeOf(context);
                hintLayer = Positioned.fill(
                  child: IgnorePointer(
                    child: Align(
                      alignment: _hintAlignment(
                        widget.textAlign,
                        resolvedDirection,
                      ),
                      child: Text(
                        widget.hint!,
                        style: hintStyle,
                        textAlign: widget.textAlign,
                        textDirection: resolvedDirection,
                        maxLines: widget.maxLines,
                        overflow: TextOverflow.ellipsis,
                        softWrap: widget.maxLines != 1,
                      ),
                    ),
                  ),
                );
              }
            }

            return _selectionGestureDetectorBuilder.buildGestureDetector(
              behavior: HitTestBehavior.translucent,
              child: Stack(
                children: [
                  ?hintLayer,
                  editable,
                  ...overlays,
                ],
              ),
            );
          },
        );
      },
    );

    final focusWrapped = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _handleKeyEvent,
      child: tapHandler,
    );

    Widget content = focusWrapped;
    if (widget.leading != null || widget.trailing != null) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (widget.leading != null) ...[
            widget.leading!,
            SizedBox(width: widget.slotSpacing),
          ],
          Expanded(child: content),
          if (widget.trailing != null) ...[
            SizedBox(width: widget.slotSpacing),
            widget.trailing!,
          ],
        ],
      );
    }
    if (widget.padding != EdgeInsets.zero) {
      content = Padding(padding: widget.padding, child: content);
    }
    if (widget.decoration != null) {
      content = DecoratedBox(decoration: widget.decoration!, child: content);
    }

    final dropdown = widget.dropdownOptionsController;
    Widget body;
    if (dropdown == null) {
      body = content;
    } else {
      final measured = LayoutBuilder(
        builder: (context, constraints) {
          // Cache the field's measured width so the menu width can default
          // to it on the next overlay rebuild.
          if (constraints.hasBoundedWidth) {
            final w = constraints.maxWidth;
            if (w != _measuredWidth) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && w != _measuredWidth) {
                  setState(() => _measuredWidth = w);
                }
              });
            }
          }
          return content;
        },
      );

      body = CompositedTransformTarget(
        link: _dropdownLink,
        child: OverlayPortal(
          controller: _dropdownPortalController,
          overlayChildBuilder: _buildDropdownOverlay,
          child: measured,
        ),
      );
    }

    if (widget.errorText == null) return body;

    // Core default: just a red colour. Size / family / weight come from
    // the surrounding [DefaultTextStyle] so the error inherits whatever
    // typography the host has set, and Material/Cupertino adapters layer
    // theme-resolved styles on top.
    final errorStyle = widget.errorTextStyle ??
        const TextStyle(color: Color(0xFFD32F2F));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        Padding(
          padding: widget.errorTextPadding,
          child: Text(widget.errorText!, style: errorStyle),
        ),
      ],
    );
  }

  Alignment _hintAlignment(TextAlign align, TextDirection? direction) {
    switch (align) {
      case TextAlign.center:
        return Alignment.topCenter;
      case TextAlign.right:
        return Alignment.topRight;
      case TextAlign.end:
        return direction == TextDirection.rtl
            ? Alignment.topLeft
            : Alignment.topRight;
      case TextAlign.left:
      case TextAlign.start:
      case TextAlign.justify:
        return direction == TextDirection.rtl
            ? Alignment.topRight
            : Alignment.topLeft;
    }
  }

  void _handleEditorTapOutside(PointerDownEvent _) {
    effectiveFocusNode.unfocus();
    final ctrl = widget.dropdownOptionsController;
    if (ctrl != null && ctrl.isOpen && widget.dropdownDismissOnTapOutside) {
      ctrl.close();
    }
  }

  Widget _buildDropdownOverlay(BuildContext context) {
    final ctrl = widget.dropdownOptionsController!;
    final builder = widget.dropdownOptionBuilder;
    assert(
      builder != null,
      'InteractiveTextField.dropdownOptionsController is set, but '
      'dropdownOptionBuilder is null. Supply an option builder so the '
      'dropdown can render rows without baking in a default UI.',
    );

    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in ctrl.options)
          _DropdownRow(
            option: option,
            selected: option.value == ctrl.selectedValue,
            builder: builder!,
            onTap: option.enabled ? () => ctrl.select(option.value) : null,
          ),
      ],
    );

    final chrome = widget.dropdownMenuChromeBuilder ?? _defaultMenuChromeBuilder;
    final menu = chrome(
      context,
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.dropdownMaxHeight),
        child: SingleChildScrollView(child: rows),
      ),
    );

    final width = widget.dropdownMenuWidth ?? _measuredWidth;
    final sized = width > 0
        ? SizedBox(width: width, child: menu)
        : menu;

    final (targetAnchor, followerAnchor) = switch (widget.dropdownMenuAlignment) {
      DropdownMenuAlignment.start =>
          (Alignment.bottomLeft, Alignment.topLeft),
      DropdownMenuAlignment.end =>
          (Alignment.bottomRight, Alignment.topRight),
      DropdownMenuAlignment.center =>
          (Alignment.bottomCenter, Alignment.topCenter),
    };

    final follower = CompositedTransformFollower(
      link: _dropdownLink,
      showWhenUnlinked: false,
      targetAnchor: targetAnchor,
      followerAnchor: followerAnchor,
      offset: widget.dropdownOffset,
      child: sized,
    );

    if (!widget.dropdownDismissOnTapOutside) return follower;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: ctrl.close,
          ),
        ),
        follower,
      ],
    );
  }
}

Widget _defaultMenuChromeBuilder(BuildContext context, Widget rows) {
  return DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: const Color(0x1F000000)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: rows,
    ),
  );
}

class _DropdownRow extends StatelessWidget {
  const _DropdownRow({
    required this.option,
    required this.selected,
    required this.builder,
    required this.onTap,
  });

  final DropdownOption option;
  final bool selected;
  final DropdownOptionBuilder builder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: builder(context, option, selected),
      ),
    );
  }
}

/// Minimal Material/Cupertino-free context menu for the editor.
/// Surfaces the standard cut / copy / paste / select-all actions using
/// only `widgets.dart` primitives.
Widget _defaultContextMenuBuilder(
  BuildContext context,
  EditableTextState editableTextState,
) {
  final items = editableTextState.contextMenuButtonItems;
  if (items.isEmpty) return const SizedBox.shrink();

  final anchor = editableTextState.contextMenuAnchors.primaryAnchor;
  return CustomSingleChildLayout(
    delegate: DesktopTextSelectionToolbarLayoutDelegate(anchor: anchor),
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x1F000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            _ContextMenuItem(
              label: _contextMenuLabel(item),
              onPressed: item.onPressed,
            ),
        ],
      ),
    ),
  );
}

String _contextMenuLabel(ContextMenuButtonItem item) {
  if (item.label != null) return item.label!;
  switch (item.type) {
    case ContextMenuButtonType.cut:
      return 'Cut';
    case ContextMenuButtonType.copy:
      return 'Copy';
    case ContextMenuButtonType.paste:
      return 'Paste';
    case ContextMenuButtonType.selectAll:
      return 'Select All';
    case ContextMenuButtonType.delete:
      return 'Delete';
    case ContextMenuButtonType.lookUp:
      return 'Look Up';
    case ContextMenuButtonType.searchWeb:
      return 'Search Web';
    case ContextMenuButtonType.share:
      return 'Share';
    case ContextMenuButtonType.liveTextInput:
      return 'Live Text';
    default:
      return '';
  }
}

class _ContextMenuItem extends StatefulWidget {
  const _ContextMenuItem({required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  State<_ContextMenuItem> createState() => _ContextMenuItemState();
}

class _ContextMenuItemState extends State<_ContextMenuItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: Container(
          color: _hovered && enabled
              ? const Color(0xFFEEF5FE)
              : const Color(0x00000000),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            widget.label,
            style: TextStyle(
              color: enabled
                  ? const Color(0xFF1F1F1F)
                  : const Color(0xFFBDBDBD),
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
