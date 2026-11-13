import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Minimal search field component with animated cancel button.
///
/// Features:
/// - Clean, borderless text field
/// - Animated cancel button (slides in on focus)
///
/// The placeholder and the cancel label come from [MaterialLocalizations],
/// which [MaterialApp] installs and [TextField] already requires as an
/// ancestor — carina's design system sits upstream of its own localizations,
/// so a string it needs is either the platform's or the caller's. [hint] and
/// [cancelLabel] are where the caller says it in the app's own words.
class CarinaSearchField extends StatefulWidget {
  /// Standard search field with animated cancel button.
  const CarinaSearchField({
    required this.onChanged,
    super.key,
    this.onSubmitted,
    this.onCancel,
    this.controller,
    this.hint,
    this.cancelLabel,
    this.autofocus = false,
    this.showCancelButton = true,
  });

  /// Compact search field without cancel button.
  const CarinaSearchField.compact({
    required this.onChanged,
    super.key,
    this.onSubmitted,
    this.controller,
    this.hint,
    this.cancelLabel,
    this.autofocus = false,
  }) : onCancel = null,
       showCancelButton = false;

  /// Called on every edit.
  final ValueChanged<String> onChanged;

  /// Called when the search action key is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Called after the cancel control cleared the field.
  final VoidCallback? onCancel;

  /// Controller for the query text.
  final TextEditingController? controller;

  /// Placeholder text. Defaults to the platform's localized search label.
  final String? hint;

  /// The word on the cancel control, drawn and announced. Defaults to the
  /// platform's localized cancel label, which is not every app's own word.
  final String? cancelLabel;

  /// Whether the field takes focus when it is first built.
  final bool autofocus;

  /// Whether the cancel control slides in while the field holds focus.
  final bool showCancelButton;

  @override
  State<CarinaSearchField> createState() => _CarinaSearchFieldState();
}

class _CarinaSearchFieldState extends State<CarinaSearchField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = FocusNode();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    widget.onChanged(_controller.text);
  }

  void _onFocusChanged() {
    setState(() => _isFocused = _focusNode.hasFocus);
  }

  void _handleCancel() {
    _controller.clear();
    _focusNode.unfocus();
    widget.onCancel?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    final strings = MaterialLocalizations.of(context);
    final cancel = widget.cancelLabel ?? strings.cancelButtonLabel;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: widget.autofocus,
            style: CarinaTypography.callout.copyWith(color: colors.label),
            textInputAction: TextInputAction.search,
            onSubmitted: widget.onSubmitted,
            decoration: InputDecoration(
              hintText: widget.hint ?? strings.searchFieldLabel,
              hintStyle: CarinaTypography.callout.copyWith(
                color: colors.tertiaryLabel,
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (widget.showCancelButton)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: _isFocused ? null : 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              opacity: _isFocused ? 1.0 : 0.0,
              child: Padding(
                padding: const EdgeInsets.only(left: CarinaSpacing.sm),
                child: Semantics(
                  button: true,
                  enabled: true,
                  label: cancel,
                  child: InkWell(
                    onTap: _handleCancel,
                    borderRadius: BorderRadius.circular(CarinaSpacing.sm),
                    child: SizedBox(
                      height: CarinaSpacing.minTouchTarget,
                      child: Center(
                        child: Text(
                          cancel,
                          style: CarinaTypography.body.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
