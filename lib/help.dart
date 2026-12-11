/// A generic in-app support surface: a hub of app-supplied sections and a
/// searchable FAQ.
///
/// Carina ships the structure and five structural labels; the app ships every
/// question, answer, category, row label and link. No FAQ copy, support
/// address or legal URL lives here.
///
/// Nothing in `carina.dart` exports this facet. An app that never imports
/// `package:carina/help.dart` pays nothing for it.
///
/// See `docs/02-architecture/help.md`.
library;

export 'src/help/help_content.dart';
export 'src/help/help_faq_search.dart';
export 'src/help/help_faq_view.dart';
export 'src/help/help_hub_view.dart';
export 'src/help/help_navigation_row.dart';
export 'src/help/help_section_header.dart';
export 'src/help/help_sheet.dart';
