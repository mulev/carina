import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../design_system/components/empty_state.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_fetch_error.dart';

/// The sentence one failed request gets.
///
/// A function of the error and the two names around it, so a debug surface can
/// show byte-for-byte the sentence a reader sees. [what] is the crumb or the
/// item's title; null means the source's front page is what failed.
String catalogFailureSentence(
  CatalogFetchError error,
  CarinaLocalizations l10n, {
  required String sourceName,
  String? what,
}) {
  final thing = what ?? l10n.catalogFrontPage;
  return switch (error) {
    CatalogBusyError() => l10n.catalogFailBusy(sourceName),
    CatalogRefusedError() => l10n.catalogFailRefused(sourceName, thing),
    CatalogGoneError() => l10n.catalogFailGone(sourceName, thing),
    CatalogSignInRequiredError() => l10n.catalogFailSignIn(sourceName),
    CatalogUnreadableResponseError() => l10n.catalogFailUnreadable(error.host),
    CatalogNetworkError() => l10n.catalogErrorNetwork,
  };
}

/// A failed request as a region: it fills whatever asked and nothing else.
///
/// No icon and no colour carries meaning here — the sentence is the whole
/// message, and the screen reader reads the text a sighted person sees.
class CatalogFailureRegion extends StatelessWidget {
  /// Draws the ending [error] got.
  const CatalogFailureRegion({
    required this.error,
    required this.sourceName,
    super.key,
    this.what,
    this.onRetry,
    this.onBackToFrontPage,
  });

  /// Why the request ended.
  final CatalogFetchError error;

  /// The source's own name, as it was saved.
  final String sourceName;

  /// What was being opened. Null when the front page failed.
  final String? what;

  /// Repeats the request that failed. Null where this region's host has no
  /// retry to offer, which is what leaves the ending with no button.
  final VoidCallback? onRetry;

  /// Returns to the source's front page. Null where the front page is what
  /// failed, or is already on screen behind this region.
  final VoidCallback? onBackToFrontPage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    // At most one button, chosen by one question — could a button change the
    // answer? A different address could (gone), the same address could
    // (everything else), or nothing could (a sign-in this app cannot give).
    final (String? label, VoidCallback? action) = switch (error) {
      CatalogGoneError() => (l10n.catalogBackToFrontPage, onBackToFrontPage),
      CatalogSignInRequiredError() => (null, null),
      CatalogBusyError() ||
      CatalogRefusedError() ||
      CatalogUnreadableResponseError() ||
      CatalogNetworkError() => (l10n.catalogTryAgain, onRetry),
    };

    return CarinaEmptyState(
      title: catalogFailureSentence(
        error,
        l10n,
        sourceName: sourceName,
        what: what,
      ),
      // The region replaces the list without anyone tapping anything, so the
      // sentence has to announce itself or a screen reader says nothing.
      announceTitle: true,
      // The empty state draws the button only when it has both, so an ending
      // whose host gave it no callback shows the sentence alone.
      actionLabel: label,
      onAction: action,
    );
  }
}
