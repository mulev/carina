import 'package:flutter/widgets.dart';

/// One filter dimension an app offers over its collection.
///
/// Genre is fablum's instance of this; komiro declares the same dimension over
/// its own enum, and a garden app would declare `species`. Carina never learns
/// what [V] is — it renders the affordance and reports the choice.
@immutable
class CollectionFilterDimension<V> {
  /// Declares a dimension over [values].
  const CollectionFilterDimension({
    required this.id,
    required this.values,
    required this.valueLabel,
    required this.selected,
    required this.onSelected,
    this.allLabel,
  });

  /// Names the dimension for the app's own wiring. Carina treats it as opaque.
  final String id;

  /// The values worth offering.
  ///
  /// Usually the ones actually present in the collection, which is a query the
  /// app owns. An empty list hides the chip row entirely.
  final List<V> values;

  /// One value's wording, resolved against the ambient locale at build time.
  final String Function(BuildContext context, V value) valueLabel;

  /// Wording for the affordance that clears the filter. Defaults to carina's
  /// own `collectionFilterAll`.
  final String Function(BuildContext context)? allLabel;

  /// The value filtered on, or null for no filter at all.
  final V? selected;

  /// Called with the value the user picked, or null when they cleared it.
  final ValueChanged<V?> onSelected;

  /// [values] in the order they should be offered: by rendered label, so the
  /// order is right in whatever language the labels came back in.
  ///
  /// Both affordances over a dimension order it the same way, which is why
  /// the rule lives here rather than twice over.
  List<V> sortedValues(BuildContext context) => [...values]
    ..sort((a, b) => valueLabel(context, a).compareTo(valueLabel(context, b)));
}
