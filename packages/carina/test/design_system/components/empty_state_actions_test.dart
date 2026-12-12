import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  List<CarinaEmptyStateAction> threeActions({
    VoidCallback? onFiles,
    VoidCallback? onUrl,
    VoidCallback? onCatalogs,
  }) => [
    CarinaEmptyStateAction(
      icon: Icons.folder_open,
      label: 'From Files',
      subtitle: 'Already on your phone',
      onTap: onFiles,
    ),
    CarinaEmptyStateAction(
      icon: Icons.link,
      label: 'Download from URL',
      subtitle: 'Paste a direct link',
      onTap: onUrl,
    ),
    CarinaEmptyStateAction(
      icon: Icons.rss_feed,
      label: 'Public Catalogs',
      subtitle: 'Free titles',
      onTap: onCatalogs,
    ),
  ];

  group('CarinaEmptyStateAction rows', () {
    testWidgets('renders every action as icon, label and subtitle', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: threeActions(
            onFiles: () {},
            onUrl: () {},
            onCatalogs: () {},
          ),
        ),
      );

      expect(find.byIcon(Icons.folder_open), findsOneWidget);
      expect(find.byIcon(Icons.link), findsOneWidget);
      expect(find.byIcon(Icons.rss_feed), findsOneWidget);
      expect(find.text('From Files'), findsOneWidget);
      expect(find.text('Paste a direct link'), findsOneWidget);
      expect(find.text('Free titles'), findsOneWidget);
    });

    testWidgets('tapping a row fires only that row callback', (tester) async {
      var files = 0;
      var url = 0;
      var catalogs = 0;
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: threeActions(
            onFiles: () => files++,
            onUrl: () => url++,
            onCatalogs: () => catalogs++,
          ),
        ),
      );

      await tester.tap(find.text('Download from URL'));
      await tester.pump();

      expect(url, 1);
      expect(files, 0);
      expect(catalogs, 0);
    });

    testWidgets('a row without a callback is dimmed and inert', (tester) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: threeActions(onFiles: () {}),
        ),
      );

      const colors = CarinaColorScheme.light;
      Color? colorOf(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;

      expect(
        tester.widget<Icon>(find.byIcon(Icons.folder_open)).color,
        colors.primary,
      );
      expect(colorOf('From Files'), colors.label);
      expect(colorOf('Already on your phone'), colors.secondaryLabel);

      expect(
        tester.widget<Icon>(find.byIcon(Icons.rss_feed)).color,
        colors.tertiaryLabel,
      );
      expect(colorOf('Public Catalogs'), colors.tertiaryLabel);
      expect(colorOf('Free titles'), colors.tertiaryLabel);

      // A null `onTap` on the InkWell is what makes the row inert.
      expect(
        tester
            .widget<InkWell>(
              find.ancestor(
                of: find.text('Public Catalogs'),
                matching: find.byType(InkWell),
              ),
            )
            .onTap,
        isNull,
      );
    });

    testWidgets('publishes one button node per row, disabled when inert', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: threeActions(onFiles: () {}),
        ),
      );

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('From Files. Already on your phone'),
        ),
        matchesSemantics(
          label: 'From Files. Already on your phone',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Public Catalogs. Free titles'),
        ),
        matchesSemantics(
          label: 'Public Catalogs. Free titles',
          isButton: true,
          hasEnabledState: true,
        ),
      );

      handle.dispose();
    });

    testWidgets('keeps every row at the minimum touch target', (tester) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: threeActions(onFiles: () {}, onUrl: () {}),
        ),
      );

      for (final label in const [
        'From Files',
        'Download from URL',
        'Public Catalogs',
      ]) {
        final row = find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first;
        expect(
          tester.getSize(row).height,
          greaterThanOrEqualTo(CarinaSpacing.minTouchTarget),
          reason: '$label row is under the 44pt target',
        );
      }
    });

    testWidgets('separates rows with one hairline divider per gap', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(title: 'Welcome', actions: threeActions()),
      );

      expect(find.byType(Divider), findsNWidgets(2));
    });

    testWidgets('omitting actions renders no rows', (tester) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaEmptyState(
          title: 'Welcome',
          description: 'Nothing yet',
        ),
      );

      expect(find.byType(InkWell), findsNothing);
      expect(find.byType(Divider), findsNothing);
    });
  });

  group('CarinaEmptyStateAction row corners', () {
    // The splash and the pressed highlight are clipped to the row's own box,
    // so a row may only round the corners it shares with the group — anything
    // else pulls the fill away from the divider.
    BorderRadius? radiusOf(WidgetTester tester, String label) => tester
        .widget<InkWell>(
          find
              .ancestor(of: find.text(label), matching: find.byType(InkWell))
              .first,
        )
        .borderRadius;

    CarinaEmptyStateAction row(String label) => CarinaEmptyStateAction(
      icon: Icons.folder_open,
      label: label,
      subtitle: 'Subtitle for $label',
      onTap: () {},
    );

    testWidgets('a lone action row rounds all four corners', (tester) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(title: 'Welcome', actions: [row('Only row')]),
      );

      expect(radiusOf(tester, 'Only row'), CarinaRadii.mdAll);
    });

    testWidgets('a row rounds only the corners it shares with the group', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: [row('First'), row('Middle'), row('Last')],
        ),
      );

      expect(radiusOf(tester, 'First'), CarinaRadii.mdTop);
      expect(radiusOf(tester, 'Middle'), BorderRadius.zero);
      expect(radiusOf(tester, 'Last'), CarinaRadii.mdBottom);
    });

    testWidgets('the group container keeps all four corners rounded', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Welcome',
          actions: [row('First'), row('Last')],
        ),
      );

      final group = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere(
            (d) => d.color == CarinaColorScheme.light.secondaryBackground,
          );

      expect(group.borderRadius, CarinaRadii.mdAll);
    });
  });
}
