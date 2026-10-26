import 'package:flutter/material.dart';

import '../design_system/components/empty_state.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_filter_answers.dart';

/// Shown when both filter answers are set and the source returned nothing.
///
/// It names the two answers that produced the emptiness and offers to drop the
/// one that narrowed last, because that is the reader's most recent decision.
class CatalogFilterEmptyState extends StatelessWidget {
  /// Draws the state the two answers in [lastNarrowed] produced.
  const CatalogFilterEmptyState({
    required this.sourceName,
    required this.kindLabel,
    required this.languageName,
    required this.lastNarrowed,
    required this.onDropLanguage,
    required this.onDropKind,
    super.key,
  });

  /// The source's own name — never translated.
  final String sourceName;

  /// The kind pill's own answer word, already in the reader's language.
  final String kindLabel;

  /// The language's name, already in the reader's language.
  final String languageName;

  /// Which of the two answers was given last.
  final CatalogFilterNarrowing lastNarrowed;

  /// Drops the language answer.
  final VoidCallback onDropLanguage;

  /// Drops the kind answer.
  final VoidCallback onDropKind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    // `none` is unreachable — this state is drawn only where both answers are
    // set — and the language narrows harder than the kind on every recorded
    // source, so it is the one a tie offers back.
    final dropsLanguage = lastNarrowed != CatalogFilterNarrowing.kind;
    return CarinaEmptyState(
      title: l10n.catalogEmptyBothTitle(kindLabel, languageName),
      description: l10n.catalogEmptyBothBody(
        sourceName,
        kindLabel,
        languageName,
      ),
      actionLabel: dropsLanguage
          ? l10n.catalogDropLanguage
          : l10n.catalogDropKind,
      onAction: dropsLanguage ? onDropLanguage : onDropKind,
    );
  }
}
