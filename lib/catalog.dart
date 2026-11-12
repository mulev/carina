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

export 'src/catalog/add_catalog_source_dialog.dart';
export 'src/catalog/catalog_acquisition_controller.dart';
export 'src/catalog/catalog_acquisition_row.dart';
export 'src/catalog/catalog_body.dart';
export 'src/catalog/catalog_browse_controllers.dart';
export 'src/catalog/catalog_browse_spec.dart';
export 'src/catalog/catalog_capabilities.dart';
export 'src/catalog/catalog_chrome.dart';
export 'src/catalog/catalog_crumb.dart';
export 'src/catalog/catalog_crumb_stack.dart';
export 'src/catalog/catalog_entry.dart';
export 'src/catalog/catalog_entry_detail.dart';
export 'src/catalog/catalog_entry_grid.dart';
export 'src/catalog/catalog_entry_grouping.dart';
export 'src/catalog/catalog_entry_list.dart';
export 'src/catalog/catalog_entry_row.dart';
export 'src/catalog/catalog_entry_tile.dart';
export 'src/catalog/catalog_failure_region.dart';
export 'src/catalog/catalog_feed.dart';
export 'src/catalog/catalog_fetch_error.dart';
export 'src/catalog/catalog_filter_answers.dart';
export 'src/catalog/catalog_filter_empty_state.dart';
export 'src/catalog/catalog_filter_offer.dart';
export 'src/catalog/catalog_filter_picker_sheet.dart';
export 'src/catalog/catalog_filter_pill.dart';
export 'src/catalog/catalog_filter_pill_row.dart';
export 'src/catalog/catalog_filter_query.dart';
export 'src/catalog/catalog_filter_slot.dart';
export 'src/catalog/catalog_front_page.dart';
export 'src/catalog/catalog_front_page_controller.dart';
export 'src/catalog/catalog_grouped_entry_list.dart';
export 'src/catalog/catalog_item_description.dart';
export 'src/catalog/catalog_item_page.dart';
export 'src/catalog/catalog_item_section.dart';
export 'src/catalog/catalog_kind_filter_controller.dart';
export 'src/catalog/catalog_language_filter_controller.dart';
export 'src/catalog/catalog_levels.dart';
export 'src/catalog/catalog_link.dart';
export 'src/catalog/catalog_open_item.dart';
export 'src/catalog/catalog_page.dart';
export 'src/catalog/catalog_page_presentation.dart';
export 'src/catalog/catalog_rail.dart';
export 'src/catalog/catalog_row_acquisition.dart';
export 'src/catalog/catalog_search_controller.dart';
export 'src/catalog/catalog_search_examples.dart';
export 'src/catalog/catalog_session.dart';
export 'src/catalog/catalog_sheet.dart';
export 'src/catalog/catalog_sheet_presentation.dart';
export 'src/catalog/catalog_shell.dart';
export 'src/catalog/catalog_source.dart';
export 'src/catalog/catalog_source_sheet.dart';
export 'src/catalog/catalog_status_line.dart';
export 'src/catalog/catalog_subject.dart';
export 'src/catalog/catalog_switcher.dart';
export 'src/catalog/catalog_switcher_list.dart';
export 'src/catalog/catalog_title.dart';
export 'src/catalog/catalog_trail_bar.dart';
export 'src/catalog/catalog_view.dart';
export 'src/catalog/catalog_ways_in_row.dart';
export 'src/catalog/catalog_ways_out_section.dart';
export 'src/catalog/catalog_website_row.dart';
export 'src/catalog/owned_items.dart';
