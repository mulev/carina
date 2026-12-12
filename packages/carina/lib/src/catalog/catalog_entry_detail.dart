import 'catalog_capabilities.dart';
import 'catalog_entry.dart';
import 'catalog_feed.dart';
import 'catalog_link.dart';
import 'catalog_source.dart';

/// Fetches the detail responses a row points at and unions them into one row.
///
/// A source whose files live on pages of their own answers a list with rows
/// that carry no acquisition link at all; opening one costs a request per
/// address the row names. A row that stands for several editions names several
/// — one per edition, each under its own identity — and the page a reader sees
/// has to be one item with every edition's files on it, not three pages.
abstract final class CatalogEntryDetail {
  /// The row [entry] opens into, with every detail response's files unioned
  /// onto it, and the first of those responses.
  ///
  /// Null when [entry] names no detail address at all, which is the caller's
  /// signal to open the page from the row it already has.
  ///
  /// The returned row keeps [entry]'s own id: an acquisition is tracked by the
  /// id it started under, and the row behind the page renders that state.
  static Future<({CatalogEntry entry, CatalogFeed feed})?> fetch(
    CatalogEntry entry, {
    required CatalogSource source,
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) async {
    final addresses = [
      for (final member in [entry, ...entry.mergedMembers])
        for (final link in member.links)
          if (link.rel == CatalogLinkRel.subsection) link.href,
    ];
    if (addresses.isEmpty) return null;

    CatalogFeed? first;
    CatalogEntry? item;
    final extraLinks = <CatalogLink>[];
    final extraCovers = <CatalogLink>[];
    for (final address in addresses) {
      final feed = await source.fetch(Uri.parse(address), caps: caps);
      first ??= feed;
      for (final row in feed.entries) {
        if (item == null) {
          item = row;
          continue;
        }
        extraLinks.addAll(row.acquisitionLinks);
        extraCovers.addAll([
          for (final link in row.links)
            if (link.rel == CatalogLinkRel.image ||
                link.rel == CatalogLinkRel.thumbnail)
              link,
        ]);
      }
    }
    if (item == null || first == null) return null;

    // An item whose own row carries no artwork takes another edition's: an
    // edition that is not a file at all has none, and nothing downstream can
    // recover one from a file it never fetched.
    final cover = item.coverUrl == null
        ? extraCovers.take(1)
        : const <CatalogLink>[];
    return (
      entry: item.withLinks([
        ...item.links,
        ...extraLinks,
        ...cover,
      ], id: entry.id),
      feed: first,
    );
  }
}
