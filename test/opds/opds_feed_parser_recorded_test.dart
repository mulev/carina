import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';
import 'package:xml/xml.dart';

/// What the parser must still be true of after any later phase adds to its
/// output, measured against Project Gutenberg's recorded responses.
///
/// The assertions are invariants rather than fixed expectations, so a phase
/// that adds a field to `CatalogEntry` does not have to rewrite this file — and a
/// phase that drops an entry, mangles a synthetic address or leaves a title
/// suffix behind still fails it.

/// The recorded XML responses, by the URL they were recorded from.
Map<String, String> recordedFeeds() {
  const root = 'test/fixtures/opds';
  final manifest =
      jsonDecode(File('$root/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  return {
    for (final entry in manifest.entries)
      if ((entry.value as Map<String, dynamic>)['status'] == 200 &&
          ((entry.value as Map<String, dynamic>)['contentType'] as String)
              .contains('xml'))
        entry.key: File(
          '$root/bodies/${(entry.value as Map<String, dynamic>)['file']}',
        ).readAsStringSync(),
  };
}

bool declaresSound(XmlElement entry) => entry.findElements('category').any((c) {
  final scheme = c.getAttribute('scheme') ?? '';
  final term = c.getAttribute('term') ?? '';
  return scheme.contains('dc/terms/DCMIType') && term.toLowerCase() == 'sound';
});

/// Every rel that offers a file to add. No `Sound` entry may carry one: the
/// catalog publishes no address for its audio, and the parser invents none.
const acquisitionRels = {
  CatalogLinkRel.acquisition,
  CatalogLinkRel.acquisitionOpenAccess,
  CatalogLinkRel.acquisitionBuy,
  CatalogLinkRel.acquisitionSample,
};

void main() {
  final parser = OpdsFeedParser(dialect: const GutenbergEntryDialect());
  final knownCodes = OpdsLanguageNames.codes;
  final knownNames = {
    for (final code in OpdsLanguageNames.codes)
      OpdsLanguageNames.nameFor(code)!,
  };
  final trailingParenthetical = RegExp(r'\(([^)]+)\)$');
  final feeds = recordedFeeds();

  test('every recorded response parses', () {
    expect(feeds, hasLength(253));

    for (final recorded in feeds.entries) {
      expect(
        () => parser.parse(recorded.value, recorded.key),
        returnsNormally,
        reason: recorded.key,
      );
    }
  });

  test('no entry is dropped', () {
    for (final recorded in feeds.entries) {
      final declared = XmlDocument.parse(
        recorded.value,
      ).rootElement.findElements('entry');
      expect(
        parser.parse(recorded.value, recorded.key).entries.length,
        declared.length,
        reason: recorded.key,
      );
    }
  });

  test('no Sound entry comes back with an acquisition link', () {
    for (final recorded in feeds.entries) {
      final declared = XmlDocument.parse(
        recorded.value,
      ).rootElement.findElements('entry').toList();
      final entries = parser.parse(recorded.value, recorded.key).entries;

      for (var i = 0; i < declared.length; i++) {
        if (!declaresSound(declared[i])) continue;

        expect(
          entries[i].links.where((l) => acquisitionRels.contains(l.rel)),
          isEmpty,
          reason: '${recorded.key} #$i',
        );
      }
    }
  });

  test('a declared language code lands on the entry', () {
    for (final recorded in feeds.entries) {
      final declared = XmlDocument.parse(
        recorded.value,
      ).rootElement.findElements('entry').toList();
      final entries = parser.parse(recorded.value, recorded.key).entries;

      for (var i = 0; i < declared.length; i++) {
        final codes = declared[i]
            .findElements('language', namespace: '*')
            .map((e) => e.innerText.trim().toLowerCase())
            .where(knownCodes.contains);
        if (codes.isEmpty) continue;

        expect(entries[i].language, codes.first, reason: '${recorded.key} #$i');
      }
    }
  });

  test('no title keeps a language parenthetical, no href stays relative', () {
    for (final recorded in feeds.entries) {
      for (final entry in parser.parse(recorded.value, recorded.key).entries) {
        final suffix = trailingParenthetical.firstMatch(entry.title);
        expect(
          suffix == null || !knownNames.contains(suffix.group(1)),
          isTrue,
          reason: '${recorded.key}: ${entry.title}',
        );

        for (final link in entry.links) {
          expect(
            Uri.parse(link.href).hasScheme,
            isTrue,
            reason: '${recorded.key}: ${link.href}',
          );
        }
      }
    }
  });

  test('a recorded second page names where it sits in its chain', () {
    const page1 =
        'https://www.gutenberg.org/ebooks/search.opds/'
        '?sort_order=downloads';
    const page2 = '$page1&start_index=26';

    final page2Feed = parser.parse(feeds[page2]!, page2);
    String hrefOn(CatalogFeed feed, CatalogLinkRel rel) =>
        feed.links.singleWhere((l) => l.rel == rel).href;

    // `rel="previous"` is the spelling in the document; a parser that only
    // knows `prev` loses it among the other relations.
    expect(hrefOn(page2Feed, CatalogLinkRel.first), page1);
    expect(hrefOn(page2Feed, CatalogLinkRel.previous), page1);
    expect(hrefOn(page2Feed, CatalogLinkRel.next), '$page1&start_index=51');

    // Page one carries none of the three, so a merge that kept its own links
    // alone would lose the two the second page added.
    final merged = parser.parse(feeds[page1]!, page1).appendPage(page2Feed);
    expect(merged.entries, hasLength(50));
    expect(hrefOn(merged, CatalogLinkRel.first), page1);
    expect(hrefOn(merged, CatalogLinkRel.previous), page1);
    expect(hrefOn(merged, CatalogLinkRel.next), '$page1&start_index=51');
    expect(merged.searchLink, isNotNull);
  });
}
