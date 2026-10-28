/// OPDS: one dialect behind carina's remote-catalog contract.
///
/// Opt in by importing this library and handing [OpdsCatalogSource] to the
/// catalog widgets. Nothing in `package:carina/carina.dart` imports it, so an
/// app that browses a different kind of source never references the parser
/// and the tree shaker drops it.
///
/// ```dart
/// CatalogPage(
///   spec: CatalogBrowseSpec(
///     source: OpdsCatalogSource(),
///     initialUrl: myCatalogFrontPage,
///     /* … */
///   ),
/// );
/// ```
library;

export 'src/opds/gutenberg_entry_dialect.dart';
export 'src/opds/opds_catalog_source.dart';
export 'src/opds/opds_entry_dialect.dart';
export 'src/opds/opds_feed_parser.dart';
export 'src/opds/opds_language_names.dart';
export 'src/opds/opds_parse_isolate.dart';
export 'src/opds/opds_search_result_merger.dart';
export 'src/opds/opds_search_template.dart';
export 'src/opds/opds_subject_vocabulary.dart';
