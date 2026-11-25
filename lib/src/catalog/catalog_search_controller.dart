import 'package:flutter/widgets.dart';

import 'catalog_capabilities.dart';

/// A source's own search service, as its record describes it.
///
/// [template] always carries a literal `{searchTerms}` and always points at
/// the source's own origin — reconciling a description document that names
/// another host is the dialect's job, done before the record is written.
@immutable
class CatalogSearchService {
  /// Holds one source's search service.
  const CatalogSearchService({required this.template, required this.examples});

  /// The address with `{searchTerms}` left in it.
  final String template;

  /// The queries the source publishes as examples, in its own words and its
  /// own order. Empty where it published none.
  final List<String> examples;

  /// The service [capabilities] documents, or null where the source documents
  /// no search at all — which is what hides every search affordance.
  static CatalogSearchService? of(CatalogCapabilities capabilities) {
    final template = capabilities.searchTemplate;
    if (template == null) return null;
    return CatalogSearchService(
      template: template,
      examples: capabilities.searchExamples,
    );
  }
}

/// One browsing session's search field state.
///
/// Owns the [textController] the session's search field draws from: that
/// field moves between the front page and the rail above a narrowed list, and
/// this object is the one place the query survives the move — which is what
/// lets [clearSearch] empty what the reader is looking at.
class CatalogSearchController extends ChangeNotifier {
  /// The text the session's search field draws from.
  ///
  /// Handed to the field `CatalogFrontPage.searchFieldFor` builds. Released by
  /// [dispose], so whoever disposes this controller disposes the text with it.
  final TextEditingController textController = TextEditingController();

  bool _isSearchActive = false;
  String? _currentSearchQuery;
  CatalogSearchService? _service;

  /// Whether the search field is open.
  bool get isSearchActive => _isSearchActive;

  /// The query currently being shown, or null when none is.
  String? get currentSearchQuery => _currentSearchQuery;

  /// Whether a search is currently being displayed.
  bool get hasActiveSearch => _currentSearchQuery != null;

  /// The source's own search service, or null where it advertises none.
  CatalogSearchService? get service => _service;

  set service(CatalogSearchService? service) {
    _service = service;
    notifyListeners();
  }

  /// Whether this source can be searched at all. The one gate on every search
  /// affordance: a field that cannot search is worse than no field.
  bool get hasSearchService => _service != null;

  /// Whether this screen is the source's own example queries: the field is
  /// open, nothing has been asked yet, and the source published something to
  /// suggest. One condition, two readers — the body draws them and the front
  /// page stands its chrome down for them.
  bool get showsSearchExamples =>
      _isSearchActive &&
      !hasActiveSearch &&
      (_service?.examples.isNotEmpty ?? false);

  /// Opens the search field.
  void activateSearch() {
    _isSearchActive = true;
    notifyListeners();
  }

  /// Substitutes [query] into the source's own template and returns the
  /// address to ask for.
  ///
  /// Returns null when the query is blank or the source advertises no search
  /// service. There is no fallback: appending a query parameter is one
  /// source's convention, and sending it to every source both guesses wrong
  /// and overwrites the tokens already in the address.
  String? performSearch(String query) {
    final trimmed = query.trim();
    final service = _service;
    if (trimmed.isEmpty || service == null) return null;

    final searchUrl = service.template.replaceAll(
      RegExp(r'\{searchTerms\}', caseSensitive: false),
      Uri.encodeComponent(trimmed),
    );

    _currentSearchQuery = trimmed;
    notifyListeners();
    return searchUrl;
  }

  /// Closes the field, empties it, and drops the query it was showing.
  void clearSearch() {
    textController.clear();
    _isSearchActive = false;
    _currentSearchQuery = null;
    notifyListeners();
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }
}
