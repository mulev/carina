/// The readings of an Atom entry that belong to one catalog rather than to
/// OPDS.
///
/// `OpdsFeedParser` holds one of these, chosen once from the catalog's record,
/// and calls it unconditionally — which is what keeps a catalog's name out of
/// the shared parser. A catalog with quirks of its own arrives as a third
/// implementation of this interface, registered by the app, never as a branch
/// in the parser.
///
/// An implementation crosses an isolate boundary with every parse, so it must
/// be a plain object: no platform channels, no open sockets, no captured
/// `BuildContext`. `const` instances with static-only state, like the two
/// carina ships, are the intended shape.
abstract interface class OpdsEntryDialect {
  /// [rawTitle] as the catalog meant it, with the language code its spelling
  /// of the title gave away when it gave one away.
  ({String title, String? languageCode}) readTitle(String rawTitle);

  /// The author this catalog published, read from the `<author><name>` text
  /// [authorName] and the `<content>` text [content].
  ///
  /// `contentIsAuthor` is true when [content] is not the entry's summary — it
  /// was read as the author, or it was read and rejected as something that is
  /// no description either, such as a download count. Either way the caller
  /// does not publish it as the summary.
  ({String? author, bool contentIsAuthor}) readAuthor({
    required String? authorName,
    required String? content,
  });

  /// The description split into the part worth reading and the apparatus
  /// behind it.
  ///
  /// [markup] is the description's own markup, exactly as the parser resolved
  /// it. A catalog that files nothing but prose answers with the whole block
  /// as the lead and no details.
  ({String? lead, String? details}) splitDescription(String markup);
}

/// A catalog with no quirks: every field is read exactly as Atom writes it.
class StandardEntryDialect implements OpdsEntryDialect {
  /// The reading that applies to every catalog nobody has written a dialect
  /// for.
  const StandardEntryDialect();

  @override
  ({String title, String? languageCode}) readTitle(String rawTitle) =>
      (title: rawTitle, languageCode: null);

  @override
  ({String? author, bool contentIsAuthor}) readAuthor({
    required String? authorName,
    required String? content,
  }) => (author: authorName, contentIsAuthor: false);

  @override
  ({String? lead, String? details}) splitDescription(String markup) =>
      (lead: markup, details: null);
}
