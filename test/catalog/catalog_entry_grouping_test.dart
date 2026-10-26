// Ported from fablum's
// test/features/opds/models/opds_entry_grouping_test.dart. The donor's
// `isBookEntry` half of "is this a way in" becomes the injected predicate,
// which is the only change.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry item(
    String id, {
    List<String> subjects = const [],
    String? author,
    String? language,
  }) => catalogEntry(
    id: id,
    links: [catalogLink(href: '/$id')],
    subjects: [for (final term in subjects) catalogSubject(term)],
    author: author,
    language: language,
  );

  List<String?> keysOf(List<CatalogEntryGroup> groups) =>
      groups.map((g) => g.key).toList();

  group('publishesNoWaysIn', () {
    test('a response holding one folder row publishes a shape of its own', () {
      final feed = catalogFeed(
        entries: [
          item('a'),
          catalogEntry(
            id: 'authors',
            links: [catalogNavigationLink(href: '/')],
          ),
        ],
      );
      expect(CatalogEntryGrouping.publishesNoWaysIn(feed), isFalse);
    });

    test('a flat list of items publishes none', () {
      final feed = catalogFeed(entries: [item('a'), item('b')]);
      expect(CatalogEntryGrouping.publishesNoWaysIn(feed), isTrue);
    });

    test('an item that is also a folder is not a way in', () {
      // A source whose files live on pages of their own writes every item row
      // as a folder; the app's own predicate is what tells them apart.
      final feed = catalogFeed(
        entries: [
          catalogEntry(
            id: 'book',
            links: [catalogNavigationLink(href: '/b')],
          ),
        ],
      );
      expect(CatalogEntryGrouping.publishesNoWaysIn(feed), isFalse);
      expect(
        CatalogEntryGrouping.publishesNoWaysIn(feed, holdsItem: (_) => true),
        isTrue,
      );
    });
  });

  group('group — subjects', () {
    test('a subject three of five rows carry heads the first group', () {
      final entries = [
        item('1', subjects: ['Love stories']),
        item('2', subjects: ['Love stories']),
        item('3', subjects: ['Love stories']),
        item('4', subjects: ['Travel']),
        item('5', subjects: ['Travel']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), ['Love stories', 'Travel']);
      expect(groups.first.entries, hasLength(3));
    });

    test('a row goes to the most widely shared subject it carries', () {
      final entries = [
        item('1', subjects: ['Love stories']),
        item('2', subjects: ['Love stories']),
        item('3', subjects: ['Love stories', 'Rare']),
        item('4', subjects: ['Rare']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), ['Love stories', null]);
      expect(groups.first.entries.map((e) => e.id), ['1', '2', '3']);
      expect(groups.last.entries.map((e) => e.id), ['4']);
    });

    test('a group of one is folded into the closing bucket', () {
      final entries = [
        item('1', subjects: ['Love stories']),
        item('2', subjects: ['Love stories']),
        item('3', subjects: ['Alone']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), ['Love stories', null]);
    });

    test('groups come out largest first, ties broken alphabetically', () {
      final entries = [
        item('1', subjects: ['Beta']),
        item('2', subjects: ['Beta']),
        item('3', subjects: ['Alpha']),
        item('4', subjects: ['Alpha']),
        item('5', subjects: ['Gamma']),
        item('6', subjects: ['Gamma']),
        item('7', subjects: ['Gamma']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), ['Gamma', 'Alpha', 'Beta']);
    });

    test('a row with no subject at all lands in the closing bucket', () {
      final entries = [
        item('1', subjects: ['Love stories']),
        item('2', subjects: ['Love stories']),
        item('3'),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(groups.last.key, isNull);
      expect(groups.last.entries.map((e) => e.id), ['3']);
    });

    test('the closing bucket exists only when something is left over', () {
      final entries = [
        item('1', subjects: ['Love stories']),
        item('2', subjects: ['Love stories']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), ['Love stories']);
    });

    test("inside a group the rows keep the response's order", () {
      final entries = [
        item('9', subjects: ['Love stories']),
        item('3', subjects: ['Love stories']),
        item('7', subjects: ['Love stories']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(groups.single.entries.map((e) => e.id), ['9', '3', '7']);
    });

    test('a blank subject is not a group', () {
      final entries = [
        item('1', subjects: ['   ']),
        item('2', subjects: ['   ']),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), [null]);
    });

    test('apparatus never heads a group', () {
      final entries = [
        catalogEntry(
          id: '1',
          subjects: [catalogSubject('Text', isSubject: false)],
        ),
        catalogEntry(
          id: '2',
          subjects: [catalogSubject('Text', isSubject: false)],
        ),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.subject,
      );
      expect(keysOf(groups), [null]);
    });
  });

  group('group — author and language', () {
    test("the author axis reads the row's own author", () {
      final entries = [
        item('1', author: 'Austen, Jane'),
        item('2', author: 'Austen, Jane'),
        item('3', author: 'Verne, Jules'),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.author,
      );
      expect(keysOf(groups), ['Austen, Jane', null]);
    });

    test("the language axis reads the row's own language", () {
      final entries = [
        item('1', language: 'fr'),
        item('2', language: 'fr'),
        item('3', language: 'en'),
      ];
      final groups = CatalogEntryGrouping.group(
        entries,
        CatalogGroupAxis.language,
      );
      expect(keysOf(groups), ['fr', null]);
    });
  });

  group('offeredAxes', () {
    test('omits an axis the rows say nothing about', () {
      final entries = [
        item('1', author: 'Austen, Jane'),
        item('2', author: 'Austen, Jane'),
      ];
      expect(CatalogEntryGrouping.offeredAxes(entries), [
        CatalogGroupAxis.author,
      ]);
    });

    test('offers every axis that produces a group of two or more', () {
      final entries = [
        item('1', subjects: ['Love stories'], author: 'A', language: 'en'),
        item('2', subjects: ['Love stories'], author: 'A', language: 'en'),
      ];
      expect(CatalogEntryGrouping.offeredAxes(entries), [
        CatalogGroupAxis.subject,
        CatalogGroupAxis.author,
        CatalogGroupAxis.language,
      ]);
    });
  });

  group('viewFor', () {
    final flat = catalogFeed(
      entries: [
        item('1', author: 'Austen, Jane'),
        item('2', author: 'Austen, Jane'),
      ],
    );

    test('groups a flat list on the first offered axis', () {
      final view = CatalogEntryGrouping.viewFor(
        flat,
        flat.entries,
        hasActiveSearch: false,
        chosenAxis: null,
      );
      expect(view?.axis, CatalogGroupAxis.author);
      expect(view?.offered, [CatalogGroupAxis.author]);
      expect(keysOf(view!.groups), ['Austen, Jane']);
    });

    test('honours the axis the reader chose while it is still offered', () {
      final feed = catalogFeed(
        entries: [
          item('1', author: 'A', language: 'en'),
          item('2', author: 'A', language: 'en'),
        ],
      );
      final view = CatalogEntryGrouping.viewFor(
        feed,
        feed.entries,
        hasActiveSearch: false,
        chosenAxis: CatalogGroupAxis.language,
      );
      expect(view?.axis, CatalogGroupAxis.language);
    });

    test('leaves a search, a way-in list and an ungroupable list alone', () {
      expect(
        CatalogEntryGrouping.viewFor(
          flat,
          flat.entries,
          hasActiveSearch: true,
          chosenAxis: null,
        ),
        isNull,
      );
      final withWayIn = catalogFeed(
        entries: [
          catalogEntry(
            id: 'authors',
            links: [catalogNavigationLink(href: '/')],
          ),
          item('1', author: 'A'),
        ],
      );
      expect(
        CatalogEntryGrouping.viewFor(
          withWayIn,
          withWayIn.entries,
          hasActiveSearch: false,
          chosenAxis: null,
        ),
        isNull,
      );
      final nothingShared = catalogFeed(entries: [item('1'), item('2')]);
      expect(
        CatalogEntryGrouping.viewFor(
          nothingShared,
          nothingShared.entries,
          hasActiveSearch: false,
          chosenAxis: null,
        ),
        isNull,
      );
      expect(
        CatalogEntryGrouping.viewFor(
          null,
          const [],
          hasActiveSearch: false,
          chosenAxis: null,
        ),
        isNull,
      );
    });
  });
}
