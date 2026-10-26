import '../catalog/catalog_feed.dart';
import 'opds_entry_dialect.dart';
import 'opds_feed_parser.dart';

/// The feed body, the base URL and the dialect one feed parse needs.
///
/// The dialect travels in the message rather than in a closure: `compute` runs
/// `Isolate.run(() => callback(message))`, so a callback written at the call
/// site would capture its enclosing `this` — for `OpdsCatalogSource` that
/// reaches `HttpService`'s socket-backed client, which cannot be sent.
typedef OpdsFeedParseRequest = ({
  String body,
  String url,
  OpdsEntryDialect dialect,
});

/// Parses `request.body` as `request.dialect` says this catalog is written.
///
/// Top-level on purpose, and it must stay free of logging: a new isolate
/// starts with fresh statics, so the observability registry is back to its
/// no-op defaults and the logger's forwarding silently goes nowhere. Plugin
/// calls are out too — a background isolate has no platform channel.
/// `OpdsCatalogSource` keeps logging on its own isolate.
CatalogFeed parseOpdsFeed(OpdsFeedParseRequest request) =>
    OpdsFeedParser(dialect: request.dialect).parse(request.body, request.url);
