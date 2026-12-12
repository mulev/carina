import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Minimalist borderless text field component.
///
/// Features:
/// - Clean borderless design matching the carina aesthetic
/// - Error message display below field
/// - Disabled state with reduced opacity
class CarinaTextField extends StatelessWidget {
  /// Creates a single- or multi-line borderless input.
  const CarinaTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.autocorrect = true,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.hintStyle,
  });

  /// Controller for the edited text.
  final TextEditingController? controller;

  /// Focus node for the underlying [TextField].
  final FocusNode? focusNode;

  /// Placeholder shown while the field is empty. Already localized.
  final String? hintText;

  /// Message shown below the field in the destructive colour. Already
  /// localized.
  final String? errorText;

  /// Whether the field accepts input. False dims the whole field.
  final bool enabled;

  /// Whether the field takes focus when it is first built.
  final bool autofocus;

  /// Whether the text is hidden, as for a password.
  final bool obscureText;

  /// Maximum number of lines. One keeps the field single-line.
  final int maxLines;

  /// Keyboard layout to request.
  final TextInputType? keyboardType;

  /// Action key the keyboard shows.
  final TextInputAction? textInputAction;

  /// Whether the platform autocorrects the text.
  final bool autocorrect;

  /// Called on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the action key is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Text style. Defaults to body type in the label colour.
  final TextStyle? style;

  /// Placeholder style. Defaults to body type in the tertiary label colour.
  final TextStyle? hintStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final effectiveStyle =
        style ?? CarinaTypography.body.copyWith(color: colors.label);
    final effectiveHintStyle =
        hintStyle ??
        CarinaTypography.body.copyWith(color: colors.tertiaryLabel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: enabled ? 1.0 : 0.5,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            autofocus: autofocus,
            obscureText: obscureText,
            maxLines: maxLines,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autocorrect: autocorrect,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: effectiveStyle,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: effectiveHintStyle,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                vertical: CarinaSpacing.sm,
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: CarinaSpacing.xs),
          Text(
            errorText!,
            style: CarinaTypography.footnote.copyWith(
              color: colors.destructive,
            ),
          ),
        ],
      ],
    );
  }
}
