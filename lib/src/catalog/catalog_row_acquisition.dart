import 'package:flutter/foundation.dart';

import 'catalog_entry.dart';
import 'catalog_entry_row.dart';

/// How one surface's acquisitions are read and acted on by the rows that draw
/// them and the item page opened from one.
///
/// One value rather than seven parameters threaded through four widgets: a
/// surface that wires Phase 19's download manager in answers all of it from
/// the same object, and a surface that acquires nothing passes null.
@immutable
class CatalogRowAcquisition {
  /// Reads status through [statusOf] and acts through the callbacks.
  const CatalogRowAcquisition({
    required this.statusOf,
    this.statusListenable,
    this.onRetry,
    this.onDismiss,
    this.onCancel,
    this.retryTooltip,
    this.retrySemanticLabel,
    this.cancelLabel,
  });

  /// This row's transfer, right now.
  final CatalogAcquisitionStatusOf statusOf;

  /// The transfers themselves, as something to listen to: an item page open
  /// while its own add runs follows it, so the button is the progress bar for
  /// as long as the transfer lasts.
  ///
  /// Null is a surface whose statuses never move under it, and its page is
  /// the page it was built with.
  final Listenable? statusListenable;

  /// Retries a failed transfer.
  final void Function(CatalogEntry entry)? onRetry;

  /// Dismisses a failed transfer.
  final void Function(CatalogEntry entry)? onDismiss;

  /// Cancels a running transfer.
  final void Function(CatalogEntry entry)? onCancel;

  /// Tooltip on the retry affordance, in the app's words.
  final String? retryTooltip;

  /// Announced for the retry affordance, where the app says it in more words
  /// than the tooltip carries. Null announces [retryTooltip].
  final String? retrySemanticLabel;

  /// Announced for the cancel affordance, in the app's words.
  final String? cancelLabel;
}
