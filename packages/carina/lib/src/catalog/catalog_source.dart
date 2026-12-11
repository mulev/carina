import 'catalog_capabilities.dart';
import 'catalog_feed.dart';

/// What carina may ask a remote source of items for.
///
/// Carina implements none of it: a source speaks some dialect — an address
/// scheme, a document format, a vocabulary of relations — and a framework that
/// picked one would be shipping that dialect to every app. The three members
/// below are the whole of what the browsing state, the front page and the
/// detail fetch ever need.
///
/// Every member answers with a [CatalogFetchError] subtype on failure, so a
/// surface can say which ending it got rather than printing an exception.
abstract interface class CatalogSource {
  /// The response at [address], which is already absolute.
  ///
  /// [caps] is the record for the source being browsed, so an implementation
  /// that needs its own timeout or dialect has it in hand.
  Future<CatalogFeed> fetch(
    Uri address, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  });

  /// [terms] sent where [caps] says to send them.
  Future<CatalogFeed> search(String terms, {required CatalogCapabilities caps});

  /// What [root] can be asked.
  ///
  /// Answers [CatalogCapabilities.stranger] for a source that documents
  /// nothing — never throws to say "I don't know", because a source nothing is
  /// known about still opens and still browses.
  Future<CatalogCapabilities> probe(Uri root);
}
