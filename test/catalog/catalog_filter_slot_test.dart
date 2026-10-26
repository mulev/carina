// Ported from the headless half of fablum's
// test/features/opds/widgets/catalog/opds_catalog_filter_slot_test.dart.
//
// The donor's slot returned widgets; carina's answers the questions and
// Phase 21b draws them, so `pills`, `over` and the empty-both widget become
// `offer`, `showsEmptyBoth` and `shownEntries` here.
import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  CatalogEntry item(String id, {String? type}) => catalogEntry(
    id: id,
    title: id,
    links: [catalogLink(href: '/$id', type: type)],
  );

  Future<
    ({
      CatalogFilterSlot slot,
      CatalogLevels levels,
      FakeCatalogSource source,
      CatalogBrowseControllers controllers,
    })
  >
  openSource({
    required CatalogCapabilities record,
    required List<CatalogEntry> items,
    CatalogSession? session,
  }) async {
    final source = FakeCatalogSource()
      ..capabilities = record
      ..feeds[front] = catalogFeed(
        title: 'A source',
        entries: [
          catalogEntry(
            id: 'popular',
            title: 'Popular',
            links: [catalogNavigationLink(href: 'https://source.test/popular')],
          ),
        ],
      )
      ..feeds['https://source.test/popular'] = catalogFeed(
        title: 'Popular',
        entries: items,
      );
    final frontPage = CatalogFrontPageController(
      source,
      sourceUrl: front,
      savedTitle: 'A saved source',
    );
    await frontPage.load();

    final controllers = CatalogBrowseControllers(
      ownedItemLookup: FakeOwnedItemLookup().call,
    );
    final levels = CatalogLevels(
      source: source,
      controllers: controllers,
      stack: CatalogCrumbStack(
        session: session ?? CatalogSession(),
        rootUrl: front,
        rootTitle: 'A saved source',
      ),
      capabilities: () =>
          frontPage.capabilities ?? CatalogCapabilities.stranger,
      frontPageItems: () => frontPage.items?.entries ?? const [],
    );
    return (
      slot: CatalogFilterSlot(
        levels,
        frontPage,
        kinds: fablumKinds,
        kindsOf: donorKindsOf,
      ),
      levels: levels,
      source: source,
      controllers: controllers,
    );
  }

  test('the offer is read off the record and the rows on screen', () async {
    final it = await openSource(
      record: const CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'fr'],
      ),
      items: [
        item('a', type: 'application/epub+zip'),
        item('b', type: 'application/pdf'),
      ],
    );

    expect(it.slot.offer?.drawsLanguagePill, isTrue);
    expect(it.slot.offer?.kinds, [epubKind, pdfKind]);
    expect(it.slot.nothingToNarrow, isFalse);
    expect(it.slot.answers.languageCode, isNull);
    expect(it.slot.answers.kind, isNull);
    expect(it.slot.answers.lastNarrowed, CatalogFilterNarrowing.none);
  });

  test('a source that answers neither question says so, once asked', () async {
    final it = await openSource(
      record: CatalogCapabilities.stranger,
      items: [item('a')],
    );
    expect(it.slot.nothingToNarrow, isTrue);
  });

  test(
    'answering writes through to the controllers and re-asks the list',
    () async {
      final it = await openSource(
        record: const CatalogCapabilities(
          languageQueryToken: 'l.',
          languageCodes: ['en', 'fr'],
        ),
        items: [item('a', type: 'application/epub+zip')],
      );
      it.source.feeds['https://source.test/popular?query=l.fr'] = catalogFeed();
      it.slot.answerLanguage('fr');
      await Future<void>.delayed(Duration.zero);

      expect(it.controllers.language.languageCode, 'fr');
      expect(
        it.source.requested.last,
        'https://source.test/popular?query=l.fr',
      );
    },
  );

  test('dropping the last answer puts the front page back, free', () async {
    final it = await openSource(
      record: const CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'fr'],
      ),
      items: [item('a', type: 'application/epub+zip')],
    );
    it.source.feeds['https://source.test/popular?query=l.fr'] = catalogFeed();
    it.slot.answerLanguage('fr');
    await Future<void>.delayed(Duration.zero);
    final asked = it.source.requested.length;

    it.slot.answerLanguage(null);
    await Future<void>.delayed(Duration.zero);
    expect(it.source.requested, hasLength(asked));
    expect(it.levels.onFrontPage, isTrue);
  });

  group('the app narrows what the source will not', () {
    List<CatalogEntry> threeRows() => [
      item('text', type: 'application/epub+zip'),
      item('audio', type: 'application/audiobook+zip'),
      item('silent'),
    ];

    Future<CatalogFilterSlot> narrowed(ItemKind? answer) async {
      final it = await openSource(
        record: const CatalogCapabilities(
          kindQueryTokens: {'audiobook': 'cat.audio'},
        ),
        items: threeRows(),
      );
      if (answer == null) return it.slot;
      // The answer re-asks the list, so the screen under it is the one the
      // source answered for that address — narrowed by the source where it
      // has a token, and by the app where it has none.
      it.source.feeds['https://source.test/popular?query=cat.audio'] =
          catalogFeed(entries: threeRows());
      it.slot.answerKind(answer);
      await Future<void>.delayed(Duration.zero);
      return it.slot;
    }

    test(
      'a kind the source holds no token for is the app\'s to narrow',
      () async {
        final slot = await narrowed(epubKind);
        expect(slot.appNarrowedKind, epubKind);
        expect(slot.shownEntries.map((e) => e.id), ['text', 'silent']);
      },
    );

    test('a kind the source answers for is not narrowed again here', () async {
      final slot = await narrowed(audiobookKind);
      expect(slot.appNarrowedKind, isNull);
      expect(slot.shownEntries, hasLength(3));
    });

    test(
      'the line names who narrowed, and counts only what the app did',
      () async {
        final slot = await narrowed(epubKind);
        expect(slot.line()?.shownCount, 2);
        expect(slot.line()?.totalCount, 3);
        expect(slot.line()?.sourceLanguage, isNull);
      },
    );

    test('nobody narrowing anything draws no line', () async {
      final slot = await narrowed(null);
      expect(slot.line(), isNull);
    });
  });

  test('both answers emptying the list is its own screen', () async {
    final it = await openSource(
      record: const CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'fr'],
      ),
      items: [item('a', type: 'application/epub+zip')],
    );
    it.source.feeds['https://source.test/popular?query=l.fr'] = catalogFeed();

    it.slot.answerLanguage('fr');
    await Future<void>.delayed(Duration.zero);
    it.slot.answerKind(pdfKind);
    await Future<void>.delayed(Duration.zero);

    expect(it.slot.answers.bothAnswered, isTrue);
    expect(it.slot.answers.lastNarrowed, CatalogFilterNarrowing.kind);
    expect(it.slot.showsEmptyBoth, isTrue);
  });

  test(
    'a restored answer is applied once the front page has arrived',
    () async {
      final session = CatalogSession()
        ..remember(
          front,
          const CatalogPlace(
            crumbs: [CatalogCrumb(url: front, title: 'A source')],
            language: 'fr',
          ),
        );
      final it = await openSource(
        record: const CatalogCapabilities(
          languageQueryToken: 'l.',
          languageCodes: ['en', 'fr'],
        ),
        items: [item('a', type: 'application/epub+zip')],
        session: session,
      );
      it.source.feeds['https://source.test/popular?query=l.fr'] = catalogFeed();

      expect(it.slot.answers.languageCode, 'fr');
      it.slot.applyRestoredAnswers();
      await Future<void>.delayed(Duration.zero);

      expect(
        it.source.requested.last,
        'https://source.test/popular?query=l.fr',
      );
    },
  );

  test('an answer a host handed in narrows nothing by itself', () async {
    final it = await openSource(
      record: const CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'fr'],
      ),
      items: [item('a', type: 'application/epub+zip')],
    );
    final asked = it.source.requested.length;
    it.slot.applyRestoredAnswers();
    await Future<void>.delayed(Duration.zero);
    expect(it.source.requested, hasLength(asked));
  });
}
