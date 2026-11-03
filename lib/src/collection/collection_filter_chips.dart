import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'collection_filter.dart';

/// A horizontally scrolling row of filter chips over one dimension.
///
/// Renders nothing at all while the dimension offers no values. The chip that
/// clears the filter is centred with the rest until the row first overflows,
/// and pinned to the leading edge afterwards, so it stays reachable however
/// far the row has been scrolled.
///
/// Values are ordered by their own label, which keeps the row alphabetical in
/// whatever language the labels came back in — carina sorts without ever
/// knowing what it is sorting.
class CollectionFilterChips<V> extends StatefulWidget {
  /// Renders [dimension] as a chip row.
  const CollectionFilterChips({required this.dimension, super.key});

  /// What the row offers, and where a tap on it goes.
  final CollectionFilterDimension<V> dimension;

  /// Keys the chip that clears the filter, for a test or a guidance overlay
  /// that needs to point at it.
  static const allChipKey = Key('carina_filter_chip_all');

  @override
  State<CollectionFilterChips<V>> createState() =>
      _CollectionFilterChipsState<V>();
}

class _CollectionFilterChipsState<V> extends State<CollectionFilterChips<V>> {
  final _scrollController = ScrollController();
  final _chipKeys = <V, GlobalKey>{};
  bool _pinAllChip = false;
  List<V> _sorted = const [];
  List<V> _sortedSource = const [];
  Locale? _sortingLocale;

  GlobalKey _keyFor(V value) => _chipKeys.putIfAbsent(value, () => GlobalKey());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateSorted();
  }

  @override
  void didUpdateWidget(covariant CollectionFilterChips<V> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.dimension.values, widget.dimension.values)) {
      _pinAllChip = false;
      _updateSorted();
    }
    if (oldWidget.dimension.selected != widget.dimension.selected) {
      _scrollToSelected();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Re-sorts only when the values or the locale actually moved: the row is
  /// rebuilt on every selection, and re-sorting there would throw away the
  /// scroll offset the user just established.
  void _updateSorted() {
    final locale = Localizations.localeOf(context);
    if (listEquals(_sortedSource, widget.dimension.values) &&
        _sortingLocale == locale) {
      return;
    }
    _sorted = List<V>.unmodifiable(widget.dimension.sortedValues(context));
    _sortedSource = List<V>.of(widget.dimension.values);
    _sortingLocale = locale;
  }

  void _scrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final selected = widget.dimension.selected;
      if (selected == null) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
          );
        }
        return;
      }
      final chipContext = _keyFor(selected).currentContext;
      if (chipContext == null) return;
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dimension.values.isEmpty) return const SizedBox.shrink();
    return _pinAllChip ? _pinnedLayout(context) : _centredLayout(context);
  }

  Widget _pinnedLayout(BuildContext context) => Row(
    children: [
      Padding(
        padding: const EdgeInsets.only(
          left: CarinaSpacing.lg,
          top: CarinaSpacing.xs,
          bottom: CarinaSpacing.xs,
        ),
        child: _allChip(context),
      ),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          controller: _scrollController,
          padding: const EdgeInsets.only(
            left: CarinaSpacing.sm,
            right: CarinaSpacing.lg,
            top: CarinaSpacing.xs,
            bottom: CarinaSpacing.xs,
          ),
          child: Row(
            children: [
              for (final (index, value) in _sorted.indexed) ...[
                if (index > 0) const SizedBox(width: CarinaSpacing.sm),
                _valueChip(context, value),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  /// All the chips together, until the first overflow pins the leading one.
  Widget _centredLayout(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.metrics.maxScrollExtent > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _pinAllChip = true);
              });
            }
            return false;
          },
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(
              horizontal: CarinaSpacing.lg,
              vertical: CarinaSpacing.xs,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth - 2 * CarinaSpacing.lg,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _allChip(context),
                  for (final value in _sorted) ...[
                    const SizedBox(width: CarinaSpacing.sm),
                    _valueChip(context, value),
                  ],
                ],
              ),
            ),
          ),
        ),
  );

  Widget _allChip(BuildContext context) => _FilterChip(
    key: CollectionFilterChips.allChipKey,
    label:
        widget.dimension.allLabel?.call(context) ??
        context.carinaL10n.collectionFilterAll,
    isSelected: widget.dimension.selected == null,
    onTap: () => widget.dimension.onSelected(null),
  );

  Widget _valueChip(BuildContext context, V value) => _FilterChip(
    key: _keyFor(value),
    label: widget.dimension.valueLabel(context, value),
    isSelected: widget.dimension.selected == value,
    onTap: () => widget.dimension.onSelected(value),
  );
}

/// One pill in the row.
///
/// Private and inline: it has a single caller, reduces no coupling of its own,
/// and reads the same whether it lives here or in the row's build method.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: CarinaRadii.lgAll,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isSelected ? colors.primary : Colors.transparent,
            borderRadius: CarinaRadii.lgAll,
          ),
          child: Text(
            label,
            style: CarinaTypography.footnote.copyWith(
              color: isSelected ? Colors.white : colors.secondaryLabel,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
