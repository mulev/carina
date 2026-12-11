import 'dart:io';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/donor_item_kinds.dart';
import '../../helpers/pinned_window.dart';

/// The two cards in a real list, under a real [CarinaTheme] — the shape a
/// collection hands them in Phase 17.
void main() {
  // A 1x1 transparent PNG, so the tiles draw a real cover file rather than
  // the fallback surface.
  const pngBytes = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
    0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
    0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ];

  const tileWidth = 150.0;
  const titles = ['Dune', 'Solaris', 'Ubik'];

  late String coverPath;

  setUp(() {
    final dir = Directory.systemTemp.createTempSync('cards_integration');
    coverPath = '${dir.path}/cover.png';
    File(coverPath).writeAsBytesSync(pngBytes);
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  Widget list(List<Widget> children, {bool isEditMode = false}) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: ListView(
        children: [
          for (final child in children)
            Builder(
              // A ListView stretches its children across the viewport, so the
              // cell's width is pinned inside a Row — a collection's grid
              // delegate does the same thing with its column count.
              builder: (context) => Row(
                children: [
                  SizedBox(
                    width: tileWidth,
                    height:
                        tileWidth / CarinaItemTile.coverAspectRatio +
                        CarinaItemTile.stripHeight(
                          context,
                          isEditMode: isEditMode,
                        ),
                    child: child,
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  testWidgets('three tiles answer their own gestures and nobody else\'s', (
    tester,
  ) async {
    pinWindow(const Size(400, 1400));
    final taps = <String>[];
    final longPresses = <String>[];
    final deletes = <String>[];

    await tester.pumpWidget(
      list([
        for (final title in titles)
          CarinaItemTile(
            title: title,
            subtitle: 'An author',
            cover: CoverSource.file(coverPath),
            kind: epubKind,
            kindSemanticLabel: 'EPUB',
            badgeLabel: 'NL',
            badgeSemanticLabel: 'Dutch',
            progress: 0.42,
            progressSemanticLabel: '42 per cent read',
            showDeleteButton: title == 'Ubik',
            deleteSemanticLabel: 'Remove',
            onTap: () => taps.add(title),
            onLongPress: () => longPresses.add(title),
            onDelete: () => deletes.add(title),
          ),
      ]),
    );

    await tester.tap(find.text('Dune'));
    await tester.longPress(find.text('Solaris'));
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();

    expect(taps, ['Dune']);
    expect(longPresses, ['Solaris']);
    expect(deletes, ['Ubik']);
  });

  testWidgets('a tile announces only the words its caller handed over', (
    tester,
  ) async {
    pinWindow(const Size(400, 1400));
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      list([
        CarinaItemTile(
          title: 'Dune',
          subtitle: 'Frank Herbert',
          cover: CoverSource.file(coverPath),
          kind: epubKind,
          kindSemanticLabel: 'EPUB',
          badgeLabel: 'NL',
          badgeSemanticLabel: 'Dutch',
          progress: 0.42,
          progressSemanticLabel: '42 per cent read',
          onTap: () {},
        ),
      ]),
    );

    expect(
      tester.getSemantics(find.byType(CarinaItemTile)).label,
      'Dune, Frank Herbert, EPUB, Dutch, 42 per cent read',
    );
    handle.dispose();
  });

  testWidgets('an edit-mode tile reports both fields and the exit', (
    tester,
  ) async {
    pinWindow(const Size(400, 1400));
    final titleEdits = <String>[];
    final subtitleEdits = <String>[];
    var exits = 0;

    await tester.pumpWidget(
      list([
        for (final title in titles)
          CarinaItemTile(
            title: title,
            subtitle: 'An author',
            cover: CoverSource.file(coverPath),
            isEditMode: true,
            showDeleteButton: true,
            deleteSemanticLabel: 'Remove',
            subtitleHint: 'Add author',
            onTitleChanged: titleEdits.add,
            onSubtitleChanged: subtitleEdits.add,
            onFieldExited: () => exits++,
          ),
      ], isEditMode: true),
    );

    final fields = find.descendant(
      of: find.byType(CarinaItemTile).first,
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, 'Dune Messiah');
    await tester.enterText(fields.last, 'Frank Herbert');
    tester.widget<TextField>(fields.first).onTapOutside!(
      const PointerDownEvent(position: Offset.zero),
    );
    await tester.pump();

    expect(titleEdits, ['Dune Messiah']);
    expect(subtitleEdits, ['Frank Herbert']);
    expect(exits, 1);
    expect(tester.takeException(), isNull);

    // The cell the collection reserved still bounds the tile: the strip
    // arithmetic holds with the editors in place.
    final context = tester.element(find.byType(CarinaItemTile).first);
    expect(
      tester.getSize(find.byType(CarinaItemTile).first).height,
      closeTo(
        tileWidth / CarinaItemTile.coverAspectRatio +
            CarinaItemTile.stripHeight(context, isEditMode: true),
        0.5,
      ),
    );
  });

  testWidgets('each row draws exactly one trailing affordance', (tester) async {
    pinWindow(const Size(500, 1400));

    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: ListView(
            children: [
              CarinaItemRow(
                title: 'Downloading',
                isDownloading: true,
                downloadProgress: 0.3,
                cancelSemanticLabel: 'Cancel',
                onCancelDownload: () {},
              ),
              CarinaItemRow(
                title: 'Failed',
                downloadFailed: true,
                retryTooltip: 'Retry',
                retrySemanticLabel: 'Download failed. Tap to retry.',
                cancelSemanticLabel: 'Cancel',
                onRetry: () {},
                onDismiss: () {},
              ),
              const CarinaItemRow(
                title: 'Owned',
                trailingWidget: Text('In your library'),
                trailingSemanticLabel: 'In your library',
              ),
              const CarinaItemRow(
                title: 'Link out',
                isLinkOut: true,
                linkOutHost: 'example.com',
              ),
              const CarinaItemRow(title: 'Folder', isNavigation: true),
            ],
          ),
        ),
      ),
    );

    Finder inRow(int index, Finder matching) => find.descendant(
      of: find.byType(CarinaItemRow).at(index),
      matching: matching,
    );

    expect(inRow(0, find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(inRow(0, find.text('30%')), findsOneWidget);
    expect(inRow(1, find.byIcon(Icons.refresh_rounded)), findsOneWidget);
    expect(inRow(2, find.text('In your library')), findsOneWidget);
    expect(inRow(3, find.byIcon(Icons.open_in_new)), findsOneWidget);
    expect(inRow(4, find.byIcon(Icons.chevron_right)), findsOneWidget);
    expect(inRow(4, find.byIcon(Icons.folder)), findsOneWidget);

    // No row borrows another's affordance.
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.open_in_new), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
