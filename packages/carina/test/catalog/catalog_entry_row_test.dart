// Ported from fablum's opds_entry_card_test.dart, opds_catalog_row_test.dart
// and opds_entry_card_owned_test.dart. The donor's unlock badge is the app's
// own words again: the row draws the mark a host hands it for a cap the host
// owns, while the tap-time gate stays an injected predicate.
import 'package:carina/catalog.dart';
import 'package:carina/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const source = 'https://source.test/front';

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: 'An item',
    author: 'An author',
    links: [catalogLink(href: 'https://source.test/$id.epub')],
  );

  CatalogEntry level(String id, {String href = 'https://source.test/shelf'}) =>
      catalogEntry(
        id: id,
        title: 'A shelf',
        summary: 'Everything on it',
        links: [catalogNavigationLink(href: href)],
      );

  Future<void> pumpRow(
    WidgetTester tester,
    CatalogEntry entry, {
    CatalogEntryPredicate? opensItem,
    bool isLinkOut = false,
    bool isOwned = false,
    String? ownedLabel = 'In your collection',
    CatalogCapMarkOf? capMarkOf,
    Listenable? capListenable,
    CatalogAcquisitionStatus status = const CatalogAcquisitionStatus(),
    String? fileType,
    void Function(CatalogEntry)? onOpenItem,
    void Function(CatalogEntry)? onOpenLevel,
    void Function(CatalogLink)? onWayOut,
    VoidCallback? onRetry,
    RecordingLauncher? launch,
    List<LocalizationsDelegate<dynamic>> delegates = const [],
  }) => pumpChrome(
    tester,
    CatalogEntryRow(
      entry: entry,
      opensItem: opensItem ?? entryOffersAcquisition,
      isLinkOut: isLinkOut,
      isOwned: isOwned,
      ownedLabel: ownedLabel,
      capMarkOf: capMarkOf,
      capListenable: capListenable,
      kind: epubKind,
      fileType: fileType,
      status: status,
      onRetry: onRetry,
      onOpenItem: onOpenItem ?? (_) {},
      onOpenLevel: onOpenLevel ?? (_) {},
      onWayOut: onWayOut,
      externalLaunch: (launch ?? RecordingLauncher()).call,
    ),
    delegates: delegates,
  );

  group('the thumbnail', () {
    testWidgets('a level with no cover draws the folder glyph', (tester) async {
      await pumpRow(tester, level('1'));

      expect(find.byIcon(Icons.folder), findsOneWidget);
      expect(find.byType(GeneratedCoverArt), findsNothing);
    });

    testWidgets('a navigation row with no cover draws the folder glyph '
        'even when it opens an item', (tester) async {
      await pumpRow(tester, level('2'), opensItem: (_) => true);

      expect(find.byIcon(Icons.folder), findsOneWidget);
      expect(find.byType(GeneratedCoverArt), findsNothing);
      expect(
        find.byIcon(Icons.chevron_right),
        findsOneWidget,
        reason: 'the row still leads somewhere',
      );
    });

    testWidgets('a row with no navigation link draws the art made from its '
        'title', (tester) async {
      await pumpRow(tester, item('3'));

      expect(find.byIcon(Icons.folder), findsNothing);
      expect(find.byType(GeneratedCoverArt), findsOneWidget);
    });
  });

  group('what a tap does', () {
    testWidgets('a row with files opens the item page', (tester) async {
      final opened = <String>[];
      await pumpRow(
        tester,
        item('1'),
        onOpenItem: (entry) => opened.add(entry.id),
        onOpenLevel: (entry) => fail('a row with files is not a level'),
      );

      await tester.tap(find.text('An item'));
      expect(opened, ['1']);
    });

    testWidgets('a row that only navigates opens the level', (tester) async {
      final opened = <String>[];
      await pumpRow(
        tester,
        level('2'),
        onOpenItem: (entry) => fail('a level is not an item'),
        onOpenLevel: (entry) => opened.add(entry.id),
      );

      await tester.tap(find.text('A shelf'));
      expect(opened, ['2']);
    });

    testWidgets('a row that leaves the source opens the browser', (
      tester,
    ) async {
      final launcher = RecordingLauncher();
      await pumpRow(
        tester,
        level('3', href: 'https://elsewhere.test/page'),
        isLinkOut: true,
        onOpenLevel: (_) => fail('a link out is not a level'),
        launch: launcher,
      );

      await tester.tap(find.text('A shelf'));
      await tester.pump();
      expect(launcher.opened.single.toString(), 'https://elsewhere.test/page');
    });

    testWidgets('a row with neither files nor a link is inert', (tester) async {
      await pumpRow(tester, catalogEntry(id: '4', title: 'Just a name'));

      expect(
        tester
            .widget<Semantics>(
              find
                  .ancestor(
                    of: find.text('Just a name'),
                    matching: find.byType(Semantics),
                  )
                  .last,
            )
            .properties
            .enabled,
        isNot(true),
      );
    });
  });

  group('what the row says', () {
    testWidgets('an owned row carries the app\'s own mark', (tester) async {
      await pumpRow(tester, item('1'), isOwned: true);

      expect(find.text('In your collection'), findsOneWidget);
    });

    testWidgets('an owned row with no word from the app draws none', (
      tester,
    ) async {
      await pumpRow(tester, item('1'), isOwned: true, ownedLabel: null);

      expect(find.text('In your collection'), findsNothing);
    });

    testWidgets('a level draws the source\'s own note', (tester) async {
      await pumpRow(tester, level('2'));

      expect(find.text('Everything on it'), findsOneWidget);
    });

    testWidgets('an item row does not draw the note', (tester) async {
      await pumpRow(
        tester,
        catalogEntry(
          id: '1',
          title: 'An item',
          summary: 'A release date',
          links: [catalogLink(href: '/1.epub')],
        ),
      );

      expect(find.text('A release date'), findsNothing);
    });

    testWidgets('a subject the source published a way out for is tappable', (
      tester,
    ) async {
      final opened = <String>[];
      final entry = catalogEntry(
        id: '1',
        title: 'An item',
        subjects: [catalogSubject('Fiction')],
        links: [
          catalogLink(href: '/1.epub'),
          catalogLink(
            href: '/fiction',
            rel: CatalogLinkRel.related,
            title: 'More Fiction',
          ),
        ],
      );
      await pumpRow(tester, entry, onWayOut: (link) => opened.add(link.href));

      await tester.tap(find.text('Fiction'));
      expect(opened, ['/fiction']);
    });

    testWidgets('the file word is the app\'s, drawn beside the chip', (
      tester,
    ) async {
      // Main drew the source's own title for the file it offers
      // (`opds_entry_card.dart:106-117` at fablum's 3eb75a2e): a catalog that
      // titled its file "EPUB (no images)" says so on the row.
      await pumpRow(tester, item('1'), fileType: 'EPUB (no images)');

      expect(find.text('EPUB (no images)'), findsOneWidget);
    });

    testWidgets('a row with no file word draws none', (tester) async {
      await pumpRow(tester, item('1'));

      expect(find.text('EPUB (no images)'), findsNothing);
    });
  });

  group('the language badge', () {
    CatalogEntry spokenIn(String? code) => catalogEntry(
      id: '1',
      title: 'An item',
      language: code,
      links: [catalogLink(href: 'https://source.test/1.epub')],
    );

    // What an app registers for language names. Without it nothing can name a
    // code, and a row that resolved one would read the same as a row that
    // passed it straight through.
    final namesLanguages = <LocalizationsDelegate<dynamic>>[
      LocaleNamesLocalizationsDelegate(),
    ];

    testWidgets('a code is drawn as its name in the reader\'s locale', (
      tester,
    ) async {
      await pumpRow(tester, spokenIn('fr'), delegates: namesLanguages);
      await tester.pumpAndSettle();

      expect(find.text('French'), findsOneWidget);
      expect(find.text('fr'), findsNothing);
    });

    testWidgets('a code nothing can name is drawn as itself', (tester) async {
      await pumpRow(tester, spokenIn('zz'), delegates: namesLanguages);
      await tester.pumpAndSettle();

      expect(find.text('zz'), findsOneWidget);
    });

    testWidgets('a row that declares no language draws no badge', (
      tester,
    ) async {
      await pumpRow(tester, spokenIn(null), delegates: namesLanguages);
      await tester.pumpAndSettle();

      expect(find.byKey(ItemRowMetadata.badgeKey), findsNothing);
    });
  });

  group('the cap mark', () {
    testWidgets('a row with no cap is the row it always was', (tester) async {
      await pumpRow(tester, item('1'));

      expect(find.text('Unlock to add'), findsNothing);
      // An app with no cap gets no builder over its rows either: the tree is
      // the one it rendered before the slot existed.
      expect(
        find.descendant(
          of: find.byType(CatalogEntryRow),
          matching: find.byType(ListenableBuilder),
        ),
        findsNothing,
      );
    });

    testWidgets('a row the app\'s cap refuses carries its words', (
      tester,
    ) async {
      await pumpRow(tester, item('1'), capMarkOf: (_) => 'Unlock to add');

      expect(find.text('Unlock to add'), findsOneWidget);
    });

    testWidgets('the mark follows the cap while the row is on screen', (
      tester,
    ) async {
      // The app's own cap, as the listenable a host hands the row.
      final cap = ValueNotifier(false);
      addTearDown(cap.dispose);
      await pumpRow(
        tester,
        item('1'),
        capMarkOf: (_) => cap.value ? 'Unlock to add' : null,
        capListenable: cap,
      );
      expect(find.text('Unlock to add'), findsNothing);

      cap.value = true;
      await tester.pump();

      expect(find.text('Unlock to add'), findsOneWidget);
    });

    testWidgets('a row the collection holds is not a row the cap refuses', (
      tester,
    ) async {
      await pumpRow(
        tester,
        item('1'),
        isOwned: true,
        capMarkOf: (_) => 'Unlock to add',
      );

      expect(find.text('In your collection'), findsOneWidget);
      expect(find.text('Unlock to add'), findsNothing);
    });
  });

  group('acquisition state', () {
    testWidgets('a transfer in flight draws its progress', (tester) async {
      await pumpRow(tester, item('1'), status: acquiring(0.4));

      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('a failed transfer offers a retry', (tester) async {
      var retried = 0;
      await pumpRow(
        tester,
        item('1'),
        status: acquireFailed,
        onRetry: () => retried++,
      );

      await tester.tap(find.byIcon(Icons.refresh_rounded));
      expect(retried, 1);
    });

    testWidgets('a status names only the fields the case cares about', (
      tester,
    ) async {
      await pumpRow(
        tester,
        item('1'),
        status: const CatalogAcquisitionStatus(
          progress: 0.5,
          isAcquiring: true,
        ),
      );

      expect(find.text('50%'), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    });
  });

  testWidgets('the row reaches the source for nothing but its own fields', (
    tester,
  ) async {
    // The address the row is drawn from never leaves this widget: the link-out
    // decision is the body's, and the row only draws what it is told.
    await pumpRow(tester, level('2', href: source));

    expect(find.text('A shelf'), findsOneWidget);
  });
}
