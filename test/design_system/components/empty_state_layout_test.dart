import 'dart:math';

import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pinned_window.dart';

void main() {
  // A 6.1" phone: the only window the numbers below mean anything in. The
  // insets are the status bar and the home indicator.
  const viewSize = Size(393, 852);
  const topInset = 41.0;
  const bottomInset = 34.0;
  const gutter = CarinaSpacing.xxl;

  /// The share of the safe free space left above the block — the -0.12
  /// alignment [CarinaEmptyState] uses, expressed as a fraction.
  const topShare = 0.44;

  void sizeView(
    WidgetTester tester, {
    Size size = viewSize,
    double top = topInset,
    double bottom = bottomInset,
  }) {
    const ratio = 3.0;
    pinWindow(size, devicePixelRatio: ratio);
    tester.view
      ..padding = FakeViewPadding(top: top * ratio, bottom: bottom * ratio)
      ..viewPadding = FakeViewPadding(top: top * ratio, bottom: bottom * ratio);
  }

  // The MediaQuery and Directionality overrides sit below MaterialApp: it
  // installs its own of both above `home`, so anything wrapped over it loses.
  Widget wrap(
    Widget child, {
    TextScaler scaler = TextScaler.noScaling,
    TextDirection direction = TextDirection.ltr,
  }) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(body: child),
        ),
      ),
    ),
  );

  List<CarinaEmptyStateAction> threeActions() => [
    CarinaEmptyStateAction(
      icon: Icons.folder_open,
      label: 'From Files',
      subtitle: 'Already on your phone',
      onTap: () {},
    ),
    CarinaEmptyStateAction(
      icon: Icons.link,
      label: 'Download from URL',
      subtitle: 'Paste a direct link',
      onTap: () {},
    ),
    CarinaEmptyStateAction(
      icon: Icons.rss_feed,
      label: 'Public Catalogs',
      subtitle: 'Free titles',
      onTap: () {},
    ),
  ];

  // A Text always fills the width it is given (TextWidthBasis.parent), so the
  // widget's own box proves nothing about alignment. These read the painted
  // glyph run instead.
  List<Rect> glyphs(WidgetTester tester, String text) {
    final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
    final origin = tester.getTopLeft(find.text(text));
    return paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        )
        .map((box) => box.toRect().shift(origin))
        .toList();
  }

  double glyphStart(WidgetTester tester, String text) =>
      glyphs(tester, text).map((rect) => rect.left).reduce(min);

  double glyphEnd(WidgetTester tester, String text) =>
      glyphs(tester, text).map((rect) => rect.right).reduce(max);

  Finder actionCard() => find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color ==
            CarinaColorScheme.light.secondaryBackground,
  );

  group('CarinaEmptyState alignment', () {
    testWidgets('title and description hang off the leading gutter', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(
          CarinaEmptyState(
            title: 'Welcome',
            description: 'Sub',
            actions: threeActions(),
          ),
        ),
      );

      // Sub-pixel slack: a glyph run starts at the first glyph's side bearing,
      // a fraction of a point inside the text's own box.
      expect(glyphStart(tester, 'Welcome'), closeTo(gutter, 0.5));
      expect(glyphStart(tester, 'Sub'), closeTo(gutter, 0.5));
    });

    testWidgets('the action card shares that gutter on both edges', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(
          CarinaEmptyState(
            title: 'Welcome',
            description: 'Sub',
            actions: threeActions(),
          ),
        ),
      );

      final card = tester.getRect(actionCard());
      expect(card.left, gutter);
      expect(card.width, viewSize.width - gutter * 2);
    });

    testWidgets('text hangs off the trailing gutter in a right-to-left '
        'locale', (tester) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(
          CarinaEmptyState(
            title: 'Welcome',
            description: 'Sub',
            actions: threeActions(),
          ),
          direction: TextDirection.rtl,
        ),
      );

      expect(
        glyphEnd(tester, 'Welcome'),
        closeTo(viewSize.width - gutter, 0.5),
      );
      expect(glyphEnd(tester, 'Sub'), closeTo(viewSize.width - gutter, 0.5));
    });

    testWidgets('a leading icon starts at the gutter at its own size', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(const CarinaEmptyState(icon: Icons.menu_book, title: 'Welcome')),
      );

      final icon = tester.getRect(find.byIcon(Icons.menu_book));
      expect(icon.left, gutter);
      expect(icon.width, 48);
    });

    testWidgets('pairs the title and the description 4pt apart', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(const CarinaEmptyState(title: 'Welcome', description: 'Sub')),
      );

      expect(
        tester.getTopLeft(find.text('Sub')).dy -
            tester.getBottomLeft(find.text('Welcome')).dy,
        CarinaSpacing.xs,
      );
    });
  });

  group('CarinaEmptyState readable width', () {
    // A 13" tablet in portrait: the window a block is reported stretched over.
    const tabletSize = Size(1032, 1376);

    // 35 ems of 17pt body text — the width the block stops growing at.
    const cap = 17.0 * 35;

    Future<Rect> pumpCard(
      WidgetTester tester, {
      TextScaler scaler = TextScaler.noScaling,
    }) async {
      sizeView(tester, size: tabletSize);
      await tester.pumpWidget(
        wrap(
          CarinaEmptyState(
            title: 'Welcome',
            description: 'Sub',
            actions: threeActions(),
          ),
          scaler: scaler,
        ),
      );
      return tester.getRect(actionCard());
    }

    testWidgets('caps the action card at the readable width', (tester) async {
      expect((await pumpCard(tester)).width, closeTo(cap - gutter * 2, 0.5));
    });

    testWidgets('centres the capped block in the window', (tester) async {
      final card = await pumpCard(tester);

      expect(card.left, closeTo(tabletSize.width - card.right, 0.5));
      expect(card.left, greaterThan(gutter));
    });

    // The cap is a readable width, defined against the active text size rather
    // than as a point constant, so it has to grow with the scaler.
    testWidgets('widens the cap with the text scaler', (tester) async {
      final scaled = await pumpCard(
        tester,
        scaler: const TextScaler.linear(1.5),
      );

      expect(scaled.width, closeTo(cap * 1.5 - gutter * 2, 0.5));
    });
  });

  group('CarinaEmptyState vertical placement', () {
    double blockTop(WidgetTester tester) =>
        tester.getTopLeft(find.text('Welcome')).dy;

    double blockHeight(WidgetTester tester) =>
        tester.getBottomLeft(find.text('Sub')).dy - blockTop(tester);

    testWidgets('leaves 44% of the safe free space above the block', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(const CarinaEmptyState(title: 'Welcome', description: 'Sub')),
      );

      final free =
          viewSize.height - topInset - bottomInset - blockHeight(tester);
      expect((blockTop(tester) - topInset) / free, closeTo(topShare, 0.005));
    });

    testWidgets('a home indicator lifts the block off the centre', (
      tester,
    ) async {
      sizeView(tester, bottom: 0);
      await tester.pumpWidget(
        wrap(const CarinaEmptyState(title: 'Welcome', description: 'Sub')),
      );
      final withoutIndicator = blockTop(tester);

      sizeView(tester);
      await tester.pumpWidget(
        wrap(const CarinaEmptyState(title: 'Welcome', description: 'Sub')),
      );

      expect(
        withoutIndicator - blockTop(tester),
        closeTo(topShare * bottomInset, 0.5),
      );
    });
  });

  group('CarinaEmptyState overflow', () {
    testWidgets('scrolls to the last action row at large text sizes', (
      tester,
    ) async {
      sizeView(tester, size: const Size(393, 400), top: 0, bottom: 0);
      await tester.pumpWidget(
        wrap(
          CarinaEmptyState(
            title: 'Welcome',
            description: 'Sub',
            actions: threeActions(),
          ),
          scaler: const TextScaler.linear(2),
        ),
      );

      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      expect(position.maxScrollExtent, greaterThan(0));

      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();

      // Scrolled to the end, the card's last row sits inside the viewport.
      expect(tester.getRect(actionCard()).bottom, lessThanOrEqualTo(400));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders inside a parent that gives it no height', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(
        wrap(
          ListView(
            children: const [
              CarinaEmptyState(title: 'Welcome', description: 'Sub'),
            ],
          ),
        ),
      );

      expect(find.text('Welcome'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
