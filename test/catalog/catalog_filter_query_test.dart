// Ported whole from fablum's
// test/features/opds/controllers/opds_filter_query_test.dart. The recorded
// catalog's token syntax is kept as the shape of a record, because that is
// what the composer reads — but the record is now built in the case rather
// than seeded by a repository.
import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';

void main() {
  const answers = CatalogCapabilities(
    languageQueryToken: 'l.',
    languageCodes: ['en', 'fr'],
    kindQueryTokens: {'audiobook': 'cat.audio'},
  );

  String apply({
    required String baseUrl,
    String? languageCode,
    ItemKind? kind,
    CatalogCapabilities capabilities = answers,
  }) => CatalogFilterQuery.apply(
    baseUrl: baseUrl,
    languageCode: languageCode,
    kind: kind,
    capabilities: capabilities,
  );

  test('leaves the order the source was already asked for alone', () {
    final composed = apply(
      baseUrl: 'https://source.test/browse?sort_order=release_date',
      languageCode: 'fr',
    );
    expect(Uri.parse(composed).queryParameters['sort_order'], 'release_date');
    expect(Uri.parse(composed).queryParameters['query'], 'l.fr');
  });

  test('invents no order where the address carried none', () {
    final composed = apply(
      baseUrl: 'https://source.test/browse',
      languageCode: 'fr',
    );
    expect(
      Uri.parse(composed).queryParameters.containsKey('sort_order'),
      isFalse,
    );
  });

  test('sends no language token to a source that answers no language', () {
    final composed = apply(
      baseUrl: 'https://source.test/browse',
      languageCode: 'fr',
      capabilities: CatalogCapabilities.stranger,
    );
    expect(composed, 'https://source.test/browse');
  });

  test('sends a kind token only where the record holds one for it', () {
    final audio = apply(
      baseUrl: 'https://source.test/browse',
      kind: audiobookKind,
    );
    expect(Uri.parse(audio).queryParameters['query'], 'cat.audio');

    final text = apply(baseUrl: 'https://source.test/browse', kind: epubKind);
    expect(text, 'https://source.test/browse');
  });

  test('a search term survives, with the answers after it', () {
    final composed = apply(
      baseUrl: 'https://source.test/search?query=austen',
      languageCode: 'fr',
      kind: audiobookKind,
    );
    expect(
      Uri.parse(composed).queryParameters['query'],
      'austen l.fr cat.audio',
    );
  });

  test('applying it twice changes nothing the first pass did not', () {
    final once = apply(
      baseUrl: 'https://source.test/search?query=austen',
      languageCode: 'fr',
      kind: audiobookKind,
    );
    final twice = apply(baseUrl: once, languageCode: 'fr', kind: audiobookKind);
    expect(twice, once);
  });

  test('an unanswered pair hands the address back untouched', () {
    const base = 'https://source.test/browse?query=austen&sort_order=downloads';
    expect(apply(baseUrl: base), base);
  });

  test('dropping both answers takes the query off the address', () {
    final composed = apply(
      baseUrl: 'https://source.test/browse',
      languageCode: 'fr',
      kind: audiobookKind,
    );
    final dropped = apply(baseUrl: composed);
    expect(Uri.parse(dropped).queryParameters.containsKey('query'), isFalse);
  });
}
