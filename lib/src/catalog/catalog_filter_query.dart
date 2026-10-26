import '../items/item_kind.dart';
import 'catalog_capabilities.dart';

/// Composes an address's query tokens from a source's filter answers.
///
/// The source's own query content — a search term, a token carina does not
/// recognise — is preserved in place; only the tokens this source's capability
/// record can itself produce are rewritten, so applying this twice to the same
/// address is idempotent.
///
/// Nothing else on the address is touched. A filter changes the question and
/// nothing else: answering a language while "Latest" is the way in must return
/// that language newest first, so the order the source was already asked for
/// survives untouched.
///
/// A reader whose search term is literally one of the source's own filter
/// tokens gets the filter instead of a literal match. Accepted: the token
/// syntax is the source's, and nothing in a response distinguishes the two.
abstract final class CatalogFilterQuery {
  /// [baseUrl] with [languageCode] and [kind] composed into its query, as
  /// [capabilities] says this source spells them.
  ///
  /// Never sends one source's syntax to another: both the predicate and the
  /// token text come from the record, and
  /// [CatalogCapabilities.stranger] answers no to both questions and carries
  /// no tokens, so a source nothing is known about is asked nothing.
  static String apply({
    required String baseUrl,
    required String? languageCode,
    required ItemKind? kind,
    required CatalogCapabilities capabilities,
  }) {
    final uri = Uri.parse(baseUrl);
    final existing = uri.queryParameters['query'];

    final ours = {
      ?capabilities.languageQueryToken,
      ...capabilities.kindQueryTokens.values,
    };
    final tokens = [
      for (final token in (existing ?? '').split(' '))
        if (token.isNotEmpty && !ours.any(token.startsWith)) token,
    ];

    if (languageCode != null && capabilities.answersLanguage) {
      tokens.add('${capabilities.languageQueryToken}$languageCode');
    }
    // Per kind, not per source: a source may document a token for one kind and
    // reject another. A kind missing from the map is narrowed by the app.
    final kindToken = kind == null
        ? null
        : capabilities.kindQueryTokens[kind.id];
    if (kindToken != null) tokens.add(kindToken);

    final rebuilt = tokens.isEmpty ? null : tokens.join(' ');
    // Leave the address byte-for-byte identical when nothing changed, so an
    // unanswered pair never re-encodes an address the source handed us.
    if (rebuilt == existing) return baseUrl;

    final params = Map<String, String>.from(uri.queryParameters);
    if (rebuilt == null) {
      params.remove('query');
    } else {
      params['query'] = rebuilt;
    }
    return uri.replace(queryParameters: params).toString();
  }
}
