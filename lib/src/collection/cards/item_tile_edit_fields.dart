import 'package:flutter/material.dart';

import '../../design_system/theme/colors.dart';
import '../../design_system/theme/spacing.dart';
import '../../design_system/theme/typography.dart';

/// Editable title and subtitle fields shown while a tile is in edit mode.
///
/// Manages its own controllers and focus nodes and reports every keystroke
/// through [onTitleChanged] and [onSubtitleChanged]. What persists those
/// reports is the app's: carina owns the editor, not the store behind it.
class ItemTileEditFields extends StatefulWidget {
  /// Creates the two inline editors over [title] and [subtitle].
  const ItemTileEditFields({
    required this.title,
    required this.subtitle,
    super.key,
    this.onTitleChanged,
    this.onSubtitleChanged,
    this.onFieldExited,
    this.subtitleHint,
  });

  /// Text the title editor opens with.
  final String title;

  /// Text the subtitle editor opens with.
  final String subtitle;

  /// Called on every keystroke in the title editor.
  final ValueChanged<String>? onTitleChanged;

  /// Called on every keystroke in the subtitle editor.
  final ValueChanged<String>? onSubtitleChanged;

  /// Called when either editor loses focus to a tap outside it.
  final VoidCallback? onFieldExited;

  /// Placeholder for the subtitle editor while it is empty — "Add author",
  /// "Add species". The caller's words; null leaves the field unhinted.
  final String? subtitleHint;

  @override
  State<ItemTileEditFields> createState() => _ItemTileEditFieldsState();
}

class _ItemTileEditFieldsState extends State<ItemTileEditFields> {
  late TextEditingController _titleController;
  late TextEditingController _subtitleController;
  late FocusNode _titleFocusNode;
  late FocusNode _subtitleFocusNode;
  bool _titleFocused = false;
  bool _subtitleFocused = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.title);
    _subtitleController = TextEditingController(text: widget.subtitle);
    _titleFocusNode = FocusNode()..addListener(_onTitleFocusChange);
    _subtitleFocusNode = FocusNode()..addListener(_onSubtitleFocusChange);
  }

  void _onTitleFocusChange() {
    setState(() => _titleFocused = _titleFocusNode.hasFocus);
  }

  void _onSubtitleFocusChange() {
    setState(() => _subtitleFocused = _subtitleFocusNode.hasFocus);
  }

  @override
  void didUpdateWidget(ItemTileEditFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title) {
      _titleController.text = widget.title;
    }
    if (oldWidget.subtitle != widget.subtitle) {
      _subtitleController.text = widget.subtitle;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _titleFocusNode.dispose();
    _subtitleFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: _buildTitleField(colors)),
        _buildSubtitleField(colors),
      ],
    );
  }

  Widget _buildTitleField(CarinaColorScheme colors) => TextField(
    controller: _titleController,
    focusNode: _titleFocusNode,
    onChanged: widget.onTitleChanged,
    onTapOutside: (_) {
      FocusScope.of(context).unfocus();
      widget.onFieldExited?.call();
    },
    style: CarinaTypography.subheadline.copyWith(
      fontWeight: FontWeight.w600,
      height: CarinaTypography.fixedLineHeight,
    ),
    maxLines: 2,
    decoration: InputDecoration(
      filled: true,
      fillColor: _titleFocused
          ? colors.fill.withValues(alpha: 0.1)
          : Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: CarinaSpacing.xs,
        vertical: CarinaSpacing.xs,
      ),
      isDense: true,
    ),
  );

  Widget _buildSubtitleField(CarinaColorScheme colors) => TextField(
    controller: _subtitleController,
    focusNode: _subtitleFocusNode,
    onChanged: widget.onSubtitleChanged,
    onTapOutside: (_) {
      FocusScope.of(context).unfocus();
      widget.onFieldExited?.call();
    },
    style: CarinaTypography.footnote.copyWith(
      color: colors.secondaryLabel,
      height: CarinaTypography.fixedLineHeight,
    ),
    maxLines: 1,
    decoration: InputDecoration(
      filled: true,
      fillColor: _subtitleFocused
          ? colors.fill.withValues(alpha: 0.1)
          : Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: CarinaSpacing.xs,
        vertical: CarinaSpacing.xs,
      ),
      isDense: true,
      hintText: widget.subtitleHint,
      hintStyle: CarinaTypography.footnote.copyWith(
        color: colors.tertiaryLabel,
      ),
    ),
  );
}
