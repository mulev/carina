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
  OpdsTitleReading readTitle(String rawTitle);

  /// The author this catalog published, read from the `<author><name>` text
  /// [authorName] and the `<content>` text [content].
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  });

  /// The description split into the part worth reading and the apparatus
  /// behind it.
  ///
  /// [markup] is the description's own markup, exactly as the parser resolved
  /// it. A catalog that files nothing but prose answers with the whole block
  /// as the lead and no details.
  OpdsDescriptionReading splitDescription(String markup);
}

/// One catalog's reading of an entry's title.
final class OpdsTitleReading {
  /// The [title] the catalog meant, with the [languageCode] its spelling gave
  /// away when it gave one away.
  const OpdsTitleReading({required this.title, this.languageCode});

  /// The title with whatever was not the title taken off it.
  final String title;

  /// The ISO 639-1 code the title's own spelling disclosed, or null when it
  /// disclosed none.
  final String? languageCode;
}

/// One catalog's reading of an entry's author.
final class OpdsAuthorReading {
  /// The [author] this catalog published, if it published one.
  const OpdsAuthorReading({this.author, this.contentIsAuthor = false});

  /// The author's name, or null when this catalog filed none.
  final String? author;

  /// True when `<content>` is not the entry's summary — it was read as the
  /// author, or it was read and rejected as something that is no description
  /// either, such as a download count. Either way the caller does not publish
  /// it as the summary.
  final bool contentIsAuthor;
}

/// One catalog's split of a description block.
final class OpdsDescriptionReading {
  /// The [lead] worth reading and the [details] apparatus behind it, either of
  /// which a catalog may leave empty.
  const OpdsDescriptionReading({this.lead, this.details});

  /// The part worth reading, or null when the block is apparatus only.
  final String? lead;

  /// The apparatus behind the lead, or null when the block is prose only.
  final String? details;
}

/// A catalog with no quirks: every field is read exactly as Atom writes it.
class StandardEntryDialect implements OpdsEntryDialect {
  /// The reading that applies to every catalog nobody has written a dialect
  /// for.
  const StandardEntryDialect();

  @override
  OpdsTitleReading readTitle(String rawTitle) =>
      OpdsTitleReading(title: rawTitle);

  @override
  OpdsAuthorReading readAuthor({
    required String? authorName,
    required String? content,
  }) => OpdsAuthorReading(author: authorName);

  @override
  OpdsDescriptionReading splitDescription(String markup) =>
      OpdsDescriptionReading(lead: markup);
}
