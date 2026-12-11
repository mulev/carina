import 'package:flutter/material.dart';

/// Everything the help surface renders.
///
/// Carina supplies no copy of its own beyond the structural labels in
/// `CarinaLocalizations`: every question, answer, category, row label and link
/// below is the app's, passed in at the call site. That is the whole seam —
/// the donor apps each hard-coded a feedback address, two legal URLs and 27
/// localized FAQ getters into the widget, and none of it generalises.
class HelpContent {
  /// Creates the content a help surface renders. Both lists may be empty.
  const HelpContent({this.sections = const [], this.faq = const []});

  /// Hub body, rendered top to bottom.
  final List<HelpSection> sections;

  /// FAQ entries. Empty means the app shipped no FAQ: a [HelpFaqRow] in the
  /// hub renders nothing and the FAQ view is unreachable.
  final List<HelpFaqEntry> faq;
}

/// A run of hub rows under one optional header.
class HelpSection {
  /// Creates a section of [rows], headed by [title] when there is one.
  const HelpSection({required this.rows, this.title});

  /// Rows of this section, in render order.
  final List<HelpRow> rows;

  /// Group header, rendered upper-cased. App copy; null renders no header.
  final String? title;
}

/// One row of the help hub.
///
/// Sealed because the hub needs three behaviours that cannot collapse into
/// one, and because a fourth kind added later must not compile until every
/// renderer handles it.
sealed class HelpRow {
  /// Allows the three subclasses below to be const.
  const HelpRow();
}

/// A row that runs app code — open a URL, show a license page, re-arm tips.
class HelpActionRow extends HelpRow {
  /// Creates a row labelled [label] that runs [onTap].
  const HelpActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = true,
  });

  /// Glyph at the leading edge of the row.
  final IconData icon;

  /// Row label. App copy.
  final String label;

  /// Runs on a tap.
  final VoidCallback onTap;

  /// False for a row that acts instead of navigating — a chevron on those
  /// promises a screen that never arrives.
  final bool showChevron;
}

/// A row that opens carina's FAQ view.
class HelpFaqRow extends HelpRow {
  /// Creates the row. [label] defaults to carina's own word for it.
  const HelpFaqRow({this.icon = Icons.help_outline, this.label});

  /// Glyph at the leading edge of the row.
  final IconData icon;

  /// Row label. Null takes the carina-owned `helpFaq` string; an app with its
  /// own word for it passes one.
  final String? label;
}

/// An app widget placed in the hub list — a feedback composer is one.
class HelpCustomRow extends HelpRow {
  /// Creates a row that renders [child] and nothing else.
  const HelpCustomRow({required this.child});

  /// The app's widget, rendered verbatim at this position in the list.
  final Widget child;
}

/// One question and its answer.
class HelpFaqEntry {
  /// Creates an entry, optionally grouped under [category] and ending in
  /// [link].
  const HelpFaqEntry({
    required this.question,
    required this.answer,
    this.category,
    this.link,
  });

  /// The question, as the user would ask it. App copy.
  final String question;

  /// The answer, revealed when the entry expands. App copy.
  final String answer;

  /// Group header. Entries with no category form their own untitled group.
  /// App copy.
  final String? category;

  /// Optional deep link shown under the answer.
  final HelpFaqLink? link;
}

/// A link under an answer.
///
/// A label and a callback, never a `Uri`: carina owns no launcher, and the app
/// may want in-app navigation rather than an external open.
class HelpFaqLink {
  /// Creates a link labelled [label] that runs [onFollow] when tapped.
  const HelpFaqLink({required this.label, required this.onFollow});

  /// Link label. App copy.
  final String label;

  /// Runs when the link is followed.
  final VoidCallback onFollow;
}
