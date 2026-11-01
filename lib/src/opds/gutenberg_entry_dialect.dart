import 'package:xml/xml.dart';

import 'opds_entry_dialect.dart';
import 'opds_language_names.dart';

/// Project Gutenberg's two departures from the Atom it serves.
///
/// Its search feeds append the language name in parentheses to a non-English
/// title (`Gevoel en verstand (Dutch)`), and it files the author in
/// `<content>` instead of `<author><name>`. Both are this catalog's own
/// habits: on a catalog nobody has seen, *The Tempest (Latin)* would lose a
/// parenthetical that means something else, and a `<content>` blurb would
/// become an author.
class GutenbergEntryDialect implements OpdsEntryDialect {
  /// The reading one particular catalog needs.
  const GutenbergEntryDialect();

  static final RegExp _trailingLanguageSuffix = RegExp(r'\s*\(([^)]+)\)\s*$');

  /// A count standing where a name should stand: digits — with or without the
  /// separators a locale writes thousands with — then one lowercase word.
  ///
  /// Matched by shape, never by the word `downloads`: this catalog serves
  /// seventy thousand items in sixty languages and the same row reads
  /// `19.052 descargas` elsewhere. A script with no lowercase letters writes a
  /// count this does not catch; the catalog sends the word in English either
  /// way. `50 Cent` is the boundary the shape rule keeps: it opens with
  /// digits and is still a name, because the word after them is capitalised.
  static final RegExp _bareCount = RegExp(
    r'^\d+(?:[ \u00A0\u202F.,]\d{3})*\s+\p{Ll}+$',
    unicode: true,
  );

  /// The label this catalog puts in front of the paragraph that is the item's
  /// own summary.
  ///
  /// It is the catalog's template, not the item's language: the recorded Dutch
  /// `/ebooks/23759.opds` carries the same English word above prose in Dutch.
  /// Matching it is therefore a fact about one catalog's generator, which is
  /// what a dialect is for — a shared parser doing this would be branching on
  /// a catalog.
  static final RegExp _summaryLabel = RegExp(r'^\s*Summary:\s*');

  @override
  OpdsTitleReading readTitle(String rawTitle) {
    final match = _trailingLanguageSuffix.firstMatch(rawTitle);
    if (match == null) return OpdsTitleReading(title: rawTitle);

    final code = OpdsLanguageNames.codeFor(match.group(1)!);
    if (code == null) return OpdsTitleReading(title: rawTitle);

    final stripped = rawTitle.substring(0, match.start).trimRight();
    if (stripped.isEmpty) return OpdsTitleReading(title: rawTitle);
    return OpdsTitleReading(title: stripped, languageCode: code);
  }

  @override
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  }) {
    final counted = content != null && _bareCount.hasMatch(content);
    final author = (authorName != null && authorName.isNotEmpty)
        ? authorName
        : (counted ? null : _shortSingleLine(content));
    // `counted` keeps a rejected count out of the summary too: the parser
    // publishes <content> as the summary exactly when this flag is false.
    return OpdsAuthorReading(
      author: author,
      contentIsAuthor: counted || author == content,
    );
  }

  /// [content] when it is short enough and unbroken enough to be a name, and
  /// null when it reads like a blurb.
  String? _shortSingleLine(String? content) =>
      content != null && content.length < 100 && !content.contains('\n')
      ? content
      : null;

  @override
  OpdsDescriptionReading splitDescription(String markup) {
    final XmlDocument document;
    try {
      // The markup is a fragment, and a fragment needs one root to parse.
      document = XmlDocument.parse('<description>$markup</description>');
    } on XmlException {
      return OpdsDescriptionReading(lead: markup);
    }

    // ponytail: paragraphs only. Across every recorded body that carries a
    // summary, `<br>` and `<a>` are always inside a `<p>` and nothing sits at
    // div level, so nothing is lost. Re-check if a feed ever files prose
    // outside a paragraph.
    final paragraphs = document.findAllElements('p').toList();
    final index = paragraphs.indexWhere(
      (paragraph) => _summaryLabel.hasMatch(paragraph.innerText),
    );
    // No summary paragraph. 102 of the 376 recorded blocks are exactly this:
    // the same generated apparatus, for an item this catalog wrote no summary
    // for. There is nothing to lead with, so the whole block is detail — and
    // returning it as the lead would print `Title:`, `EBook No.` and `Rights:`
    // on the page, which is the thing this split exists to stop.
    if (index < 0) {
      return paragraphs.isEmpty
          ? OpdsDescriptionReading(lead: markup)
          : OpdsDescriptionReading(details: markup);
    }

    final summary = paragraphs[index];
    final texts = summary.children.whereType<XmlText>().toList();
    if (texts.isNotEmpty) {
      texts.first.value = texts.first.value.replaceFirst(_summaryLabel, '');
    }

    // Every other paragraph, in the catalog's order. The summary is in the
    // lead and nowhere else.
    final details = [
      for (var i = 0; i < paragraphs.length; i++)
        if (i != index) paragraphs[i].toXmlString(),
    ].join();

    return OpdsDescriptionReading(
      lead: summary.toXmlString(),
      details: details.isEmpty ? null : details,
    );
  }
}
