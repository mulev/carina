import 'package:carina/opds.dart';

/// A second reading, so a case can assert *that* a dialect was selected
/// without the package knowing any catalog's habits.
///
/// Selection is generic machinery and keeps its coverage here; the readings of
/// a named catalog belong to the app that names it. This double is what the
/// Gutenberg dialect used to stand in for: its readings differ from
/// [StandardEntryDialect] in one visible way each, which is all a selection
/// assertion needs.
class SecondEntryDialect implements OpdsEntryDialect {
  /// The reading a record selects instead of the standard one.
  const SecondEntryDialect();

  @override
  OpdsTitleReading readTitle(String rawTitle) =>
      OpdsTitleReading(title: rawTitle.toUpperCase());

  @override
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  }) => OpdsAuthorReading(
    author: content ?? authorName,
    // The content was read as the author, so the parser must not publish it as
    // the summary as well.
    contentIsAuthor: content != null,
  );

  @override
  OpdsDescriptionReading splitDescription(String markup) =>
      OpdsDescriptionReading(lead: markup, details: markup);
}
