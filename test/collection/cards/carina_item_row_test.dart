import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/images.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/donor_item_kinds.dart';
import '../../helpers/semantics_traversal.dart';

void main() {
  Widget wrap(Widget widget) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: SingleChildScrollView(child: widget)),
  );

  // A row that draws a remote cover needs the cache its caller holds; nothing
  // here waits for bytes, so the client only has to exist.
  RemoteImageCache idleCache() => RemoteImageCache(
    client: MockClient((request) async => http.Response('idle', 404)),
  );

  group('CarinaItemRow', () {
    group('right-side slot', () {
      testWidgets('a plain row shows no right-side widget', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemRow(title: 'Test Item')));

        expect(find.byIcon(Icons.download), findsNothing);
        expect(find.byIcon(Icons.chevron_right), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      testWidgets('a navigation row shows the chevron regardless of onTap', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemRow(title: 'Category', isNavigation: true)),
        );
        expect(find.byIcon(Icons.chevron_right), findsOneWidget);

        await tester.pumpWidget(
          wrap(
            CarinaItemRow(title: 'Category', isNavigation: true, onTap: () {}),
          ),
        );
        expect(find.byIcon(Icons.chevron_right), findsOneWidget);
        expect(find.byIcon(Icons.download), findsNothing);
      });

      testWidgets('a downloading row shows the progress ring', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemRow(title: 'Test Item', isDownloading: true)),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('a downloading row at 50% shows "50%"', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              isDownloading: true,
              downloadProgress: 0.5,
            ),
          ),
        );

        expect(find.text('50%'), findsOneWidget);
      });

      testWidgets('a downloading row with no progress shows no label', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemRow(title: 'Test Item', isDownloading: true)),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.textContaining('%'), findsNothing);
      });

      testWidgets('a custom trailing widget takes the slot', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              isNavigation: true,
              trailingWidget: Text('Owned'),
            ),
          ),
        );

        expect(find.text('Owned'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right), findsNothing);
      });

      testWidgets('a link-out row shows the open-in-new glyph', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              isLinkOut: true,
              linkOutHost: 'example.com',
            ),
          ),
        );

        expect(find.byIcon(Icons.open_in_new), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right), findsNothing);
      });
    });

    group('kind chip', () {
      testWidgets('omitting the kind renders no chip', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemRow(title: 'Test Item', fileType: 'EPUB')),
        );

        expect(find.byKey(ItemKindChip.chipKey), findsNothing);
        expect(find.text('EPUB'), findsOneWidget);
      });

      testWidgets('a kind renders its glyph beside the file type', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              fileType: 'EPUB (no images)',
              kind: epubKind,
            ),
          ),
        );

        expect(find.byKey(ItemKindChip.chipKey), findsOneWidget);
        expect(find.byIcon(Icons.menu_book), findsOneWidget);
        expect(find.byKey(CarinaChip.liveDotKey), findsNothing);
        expect(find.text('EPUB (no images)'), findsOneWidget);
      });

      testWidgets('showsLiveDot overlays the live dot on the glyph', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              kind: audiobookKind,
              showsLiveDot: true,
            ),
          ),
        );

        expect(find.byIcon(Icons.headphones), findsOneWidget);
        expect(find.byKey(CarinaChip.liveDotKey), findsOneWidget);
      });

      testWidgets('the kind label is the row\'s, not the chip\'s', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              kind: audiobookKind,
              kindSemanticLabel: 'Audiobook',
            ),
          ),
        );

        expect(
          tester.getSemantics(find.byType(CarinaItemRow)).label,
          'Test Item, Audiobook',
        );
        expect(
          find.bySemanticsLabel('Audiobook'),
          findsNothing,
          reason: 'the chip is drawn, not announced: the row says it once',
        );

        handle.dispose();
      });
    });

    // One node per row, composed here, with the art and the text column that
    // fed the label announcing nothing. The trailing download controls are
    // real controls and keep their nodes.
    group('merged semantics', () {
      testWidgets('the row is one labelled button node', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              subtitle: 'Test Author',
              kind: audiobookKind,
              showsLiveDot: true,
              kindSemanticLabel: 'Audiobook',
              badgeLabel: 'Dutch',
              cover: const CoverSource.network('https://example.com/c.jpg'),
              imageCache: idleCache(),
              categories: const ['Fiction'],
              onTap: () {},
            ),
          ),
        );

        final node = tester.getSemantics(find.byType(CarinaItemRow));
        expect(semanticsLabelsInTraversalOrder(node), [
          'Test Item, Test Author, Audiobook, Dutch',
        ]);
        expect(node, containsSemantics(isButton: true, isEnabled: true));
        handle.dispose();
      });

      testWidgets('the trailing mark is announced inside that one label', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              subtitle: 'Test Author',
              trailingWidget: const Text('In your library'),
              trailingSemanticLabel: 'In your library',
              onTap: () {},
            ),
          ),
        );

        expect(
          semanticsLabelsInTraversalOrder(
            tester.getSemantics(find.byType(CarinaItemRow)),
          ),
          ['Test Item, Test Author, In your library'],
        );
        expect(find.bySemanticsLabel('In your library'), findsNothing);
        expect(find.text('In your library'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('a failed download keeps retry and cancel as own nodes', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              downloadFailed: true,
              retrySemanticLabel: 'Download failed. Tap to retry.',
              retryTooltip: 'Retry',
              cancelSemanticLabel: 'Cancel',
              onRetry: () {},
              onDismiss: () {},
            ),
          ),
        );

        final labels = semanticsLabelsInTraversalOrder(
          tester.getSemantics(find.byType(CarinaItemRow)),
        );
        expect(labels.first, 'Test Item');
        expect(labels, hasLength(3));
        expect(labels[1], contains('Download failed'));
        expect(labels[2], 'Cancel');
        handle.dispose();
      });

      testWidgets('a category chip that leads somewhere keeps its node', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Pride and Prejudice',
              categories: const ['Love stories', 'Domestic fiction'],
              categoryActions: {'Love stories': () {}},
              onTap: () {},
            ),
          ),
        );

        expect(
          semanticsLabelsInTraversalOrder(
            tester.getSemantics(find.byType(CarinaItemRow)),
          ),
          ['Pride and Prejudice', 'Love stories'],
          reason:
              'a way out is a control and keeps its node; a chip that leads '
              'nowhere is one of the words the row already said',
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Love stories')),
          containsSemantics(isButton: true),
        );
        handle.dispose();
      });
    });

    group('download failed and cancel states', () {
      testWidgets('a failed download freezes a destructive ring', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              downloadFailed: true,
              downloadProgress: 0.3,
              onRetry: () {},
              onDismiss: () {},
            ),
          ),
        );

        final colors = tester.element(find.byType(CarinaItemRow)).carinaColors;
        final ring = tester.widget<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        );
        expect(ring.value, 0.3);
        expect(ring.color, colors.destructive);
        final refresh = tester.widget<Icon>(find.byIcon(Icons.refresh_rounded));
        expect(refresh.color, colors.destructive);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      });

      testWidgets('retry fires onRetry and dismiss fires onDismiss', (
        tester,
      ) async {
        var retried = false;
        var dismissed = false;
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              downloadFailed: true,
              onRetry: () => retried = true,
              onDismiss: () => dismissed = true,
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.refresh_rounded));
        expect(retried, isTrue);
        await tester.tap(find.byIcon(Icons.close_rounded));
        expect(dismissed, isTrue);
      });

      testWidgets('the failed indicator carries the caller\'s labels', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              downloadFailed: true,
              retrySemanticLabel: 'Download failed. Tap to retry.',
              retryTooltip: 'Retry',
              cancelSemanticLabel: 'Cancel',
              onRetry: () {},
              onDismiss: () {},
            ),
          ),
        );

        expect(
          find.bySemanticsLabel(RegExp('Download failed')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel(RegExp('Cancel')), findsOneWidget);
        expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, 'Retry');
        handle.dispose();
      });

      testWidgets('downloading with onCancelDownload shows a labelled cancel', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var cancelled = false;
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Test Item',
              isDownloading: true,
              downloadProgress: 0.3,
              cancelSemanticLabel: 'Cancel',
              onCancelDownload: () => cancelled = true,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('Cancel')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        expect(cancelled, isTrue);
        handle.dispose();
      });

      testWidgets('downloading without onCancelDownload shows no cancel', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              isDownloading: true,
              downloadProgress: 0.3,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsNothing);
      });
    });

    group('badge', () {
      testWidgets('renders a badge with the caller\'s label', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemRow(title: 'Test Item', badgeLabel: 'Dutch')),
        );

        expect(find.byKey(ItemRowMetadata.badgeKey), findsOneWidget);
        expect(find.text('Dutch'), findsOneWidget);
      });

      testWidgets('renders no badge when badgeLabel is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemRow(title: 'Test Item')));

        expect(find.byKey(ItemRowMetadata.badgeKey), findsNothing);
      });

      testWidgets('the badge coexists with category chips', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Test Item',
              badgeLabel: 'Dutch',
              categories: ['Fiction'],
            ),
          ),
        );

        expect(find.byKey(ItemRowMetadata.badgeKey), findsOneWidget);
        expect(find.text('Dutch'), findsOneWidget);
        expect(find.text('Fiction'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(ItemRowMetadata.badgeKey),
            matching: find.text('Fiction'),
          ),
          findsNothing,
        );
      });
    });

    group('category actions', () {
      testWidgets('a chip the map names fires its own handler', (tester) async {
        var chipTaps = 0;
        var cardTaps = 0;
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Pride and Prejudice',
              categories: const ['Love stories', 'Domestic fiction'],
              categoryActions: {'Love stories': () => chipTaps++},
              onTap: () => cardTaps++,
            ),
          ),
        );

        await tester.tap(find.text('Love stories'));
        await tester.pump();

        expect(chipTaps, 1);
        expect(cardTaps, 0);
      });

      testWidgets('a chip the map does not name has no tap target', (
        tester,
      ) async {
        var cardTaps = 0;
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Pride and Prejudice',
              categories: const ['Love stories', 'Domestic fiction'],
              categoryActions: {'Love stories': () {}},
              onTap: () => cardTaps++,
            ),
          ),
        );

        // The row's own InkWell, and one more for the single named chip.
        expect(find.byType(InkWell), findsNWidgets(2));

        // Nothing of the chip's own answers, so the tap lands on the row — a
        // decorative chip is part of the row, not a hole in it.
        await tester.tap(find.text('Domestic fiction'));
        await tester.pump();

        expect(cardTaps, 1);
      });

      testWidgets('with no map at all every chip renders as it always did', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemRow(
              title: 'Pride and Prejudice',
              categories: ['Love stories', 'Domestic fiction'],
            ),
          ),
        );

        expect(find.text('Love stories'), findsOneWidget);
        expect(find.text('Domestic fiction'), findsOneWidget);
        expect(find.byType(InkWell), findsOneWidget);
      });
    });

    group('cover', () {
      testWidgets('draws the generated art when no cover is given', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaItemRow(title: 'Ulysses')));

        expect(find.byType(GeneratedCoverArt), findsOneWidget);
      });

      testWidgets('forwards the cover and the cache to the thumbnail', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaItemRow(
              title: 'Ulysses',
              cover: const CoverSource.network('https://example.com/c.jpg'),
              imageCache: idleCache(),
            ),
          ),
        );

        expect(find.byType(Image), findsOneWidget);
      });
    });
  });
}
