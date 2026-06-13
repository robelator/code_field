import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controller.dart';
import 'dropdown.dart';
import 'field.dart';

/// A Material-themed [InteractiveTextField].
///
/// Reads defaults from the ambient [ThemeData] (cursor color, selection
/// color, text style, selection handles, context menu) so the field
/// matches the rest of a Material app without manual styling.
///
/// All parameters override the theme-resolved defaults when supplied.
class MaterialInteractiveTextField extends StatelessWidget {
  const MaterialInteractiveTextField({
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
    this.cursorColor,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius = const Radius.circular(2.0),
    this.backgroundCursorColor,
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
  final Color? cursorColor;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final Color? backgroundCursorColor;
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
  final Duration baseStyleAnimationDuration;
  final Curve baseStyleAnimationCurve;
  final MouseCursor? mouseCursor;
  final bool cursorOpacityAnimates;
  final bool forcePressEnabled;

  /// See [InteractiveTextField.leading].
  final Widget? leading;

  /// See [InteractiveTextField.trailing].
  final Widget? trailing;

  /// See [InteractiveTextField.slotSpacing].
  final double slotSpacing;

  /// See [InteractiveTextField.dropdownOptionsController].
  final DropdownOptionsController? dropdownOptionsController;

  /// See [InteractiveTextField.dropdownOptionBuilder].
  final DropdownOptionBuilder? dropdownOptionBuilder;

  /// See [InteractiveTextField.dropdownMenuChromeBuilder].
  final DropdownMenuChromeBuilder? dropdownMenuChromeBuilder;

  /// See [InteractiveTextField.dropdownMenuAlignment].
  final DropdownMenuAlignment dropdownMenuAlignment;

  /// See [InteractiveTextField.dropdownMaxHeight].
  final double dropdownMaxHeight;

  /// See [InteractiveTextField.dropdownMenuWidth].
  final double? dropdownMenuWidth;

  /// See [InteractiveTextField.dropdownOffset].
  final Offset dropdownOffset;

  /// See [InteractiveTextField.dropdownDismissOnTapOutside].
  final bool dropdownDismissOnTapOutside;

  /// See [InteractiveTextField.inputFormatters].
  final List<TextInputFormatter>? inputFormatters;

  /// See [InteractiveTextField.autofillHints].
  final Iterable<String>? autofillHints;

  /// See [InteractiveTextField.obscuringCharacter].
  final String obscuringCharacter;

  /// See [InteractiveTextField.restorationId].
  final String? restorationId;

  /// See [InteractiveTextField.obscureTextNotifier].
  final ValueListenable<bool>? obscureTextNotifier;

  /// See [InteractiveTextField.hint].
  final String? hint;

  /// See [InteractiveTextField.hintStyle].
  final TextStyle? hintStyle;

  /// See [InteractiveTextField.hintWidget].
  final Widget? hintWidget;

  /// See [InteractiveTextField.errorText].
  final String? errorText;

  /// See [InteractiveTextField.errorTextStyle].
  final TextStyle? errorTextStyle;

  /// See [InteractiveTextField.errorTextPadding].
  final EdgeInsetsGeometry errorTextPadding;

  static Widget _adaptiveContextMenu(
    BuildContext context,
    EditableTextState state,
  ) {
    return AdaptiveTextSelectionToolbar.editableText(
      editableTextState: state,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionTheme = TextSelectionTheme.of(context);

    final resolvedCursorColor = cursorColor ??
        selectionTheme.cursorColor ??
        theme.colorScheme.primary;
    final resolvedSelectionColor = selectionColor ??
        selectionTheme.selectionColor ??
        theme.colorScheme.primary.withValues(alpha: 0.4);
    final resolvedStyle = style ?? theme.textTheme.bodyLarge;
    final resolvedBackgroundCursorColor =
        backgroundCursorColor ?? const Color(0xFF999999);

    return InteractiveTextField(
      controller: controller,
      focusNode: focusNode,
      style: resolvedStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      textCapitalization: textCapitalization,
      autofocus: autofocus,
      readOnly: readOnly,
      enabled: enabled,
      obscureText: obscureText,
      maxLines: maxLines,
      minLines: minLines,
      expands: expands,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      cursorColor: resolvedCursorColor,
      cursorWidth: cursorWidth,
      cursorHeight: cursorHeight,
      cursorRadius: cursorRadius,
      backgroundCursorColor: resolvedBackgroundCursorColor,
      selectionColor: resolvedSelectionColor,
      selectionControls: selectionControls ?? materialTextSelectionControls,
      showCursor: showCursor,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onEditingComplete: onEditingComplete,
      onTap: onTap,
      scrollPadding: scrollPadding,
      enableInteractiveSelection: enableInteractiveSelection,
      enableSuggestions: enableSuggestions,
      autocorrect: autocorrect,
      smartDashesType: smartDashesType,
      smartQuotesType: smartQuotesType,
      contextMenuBuilder: contextMenuBuilder ?? _adaptiveContextMenu,
      scrollController: scrollController,
      scrollPhysics: scrollPhysics,
      strutStyle: strutStyle,
      textHeightBehavior: textHeightBehavior,
      textWidthBasis: textWidthBasis,
      decoration: decoration,
      padding: padding,
      locale: locale,
      baseStyleAnimationDuration: baseStyleAnimationDuration,
      baseStyleAnimationCurve: baseStyleAnimationCurve,
      mouseCursor: mouseCursor,
      cursorOpacityAnimates: cursorOpacityAnimates,
      forcePressEnabled: forcePressEnabled,
      leading: leading,
      trailing: trailing,
      slotSpacing: slotSpacing,
      dropdownOptionsController: dropdownOptionsController,
      dropdownOptionBuilder: dropdownOptionBuilder,
      dropdownMenuChromeBuilder: dropdownMenuChromeBuilder,
      dropdownMenuAlignment: dropdownMenuAlignment,
      dropdownMaxHeight: dropdownMaxHeight,
      dropdownMenuWidth: dropdownMenuWidth,
      dropdownOffset: dropdownOffset,
      dropdownDismissOnTapOutside: dropdownDismissOnTapOutside,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      obscuringCharacter: obscuringCharacter,
      restorationId: restorationId,
      obscureTextNotifier: obscureTextNotifier,
      hint: hint,
      hintStyle: hintStyle ??
          resolvedStyle?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
      hintWidget: hintWidget,
      errorText: errorText,
      errorTextStyle: errorTextStyle ??
          theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
      errorTextPadding: errorTextPadding,
    );
  }
}
