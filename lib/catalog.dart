/// Carina's remote catalog: the feed contract, its headless state and the
/// browsing chrome built on it.
///
/// The contract is protocol-shaped and carries no dialect: there is no format
/// table, no host name and no document grammar in it. An app supplies a
/// [CatalogSource] — one implementation per dialect it wants to browse — and
/// carina does the rest: trail, filters, search, paging and the marks that say
/// which rows the collection already holds.
///
/// Phase 21b adds the chrome that draws all of it.
library;

export 'src/catalog/catalog_browse_controllers.dart';
export 'src/catalog/catalog_capabilities.dart';
export 'src/catalog/catalog_crumb.dart';
export 'src/catalog/catalog_crumb_stack.dart';
export 'src/catalog/catalog_entry.dart';
export 'src/catalog/catalog_entry_detail.dart';
export 'src/catalog/catalog_entry_grouping.dart';
export 'src/catalog/catalog_feed.dart';
export 'src/catalog/catalog_fetch_error.dart';
export 'src/catalog/catalog_filter_answers.dart';
export 'src/catalog/catalog_filter_offer.dart';
export 'src/catalog/catalog_filter_query.dart';
export 'src/catalog/catalog_filter_slot.dart';
export 'src/catalog/catalog_front_page_controller.dart';
export 'src/catalog/catalog_kind_filter_controller.dart';
export 'src/catalog/catalog_language_filter_controller.dart';
export 'src/catalog/catalog_levels.dart';
export 'src/catalog/catalog_link.dart';
export 'src/catalog/catalog_search_controller.dart';
export 'src/catalog/catalog_session.dart';
export 'src/catalog/catalog_source.dart';
export 'src/catalog/catalog_status_line.dart';
export 'src/catalog/catalog_subject.dart';
export 'src/catalog/owned_items.dart';
