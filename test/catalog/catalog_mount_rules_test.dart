// Ported from fablum's opds_mount_rules_test.dart, catalog_accessibility_
// rules_test.dart and catalog_focus_order_test.dart: the rules that hold over
// every catalog surface rather than inside one widget.
import 'dart:io';

import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/semantics_traversal.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';
  const popular = 'https://source.test/popular';

  FakeCatalogSource openSource() => FakeCatalogSource()
    ..capabilities = const CatalogCapabilities(
      sourceDialect: 'test',
      primaryWayIn: popular,
    )
    ..feeds[front] = catalogFeed(
      title: 'A source',
      entries: [
        catalogEntry(
          id: 'popular',
          title: 'Popular',
          links: [catalogNavigationLink(href: popular)],
        ),
      ],
    )
    ..feeds[popular] = catalogFeed(
      title: 'Popular',
      entries: [
        catalogEntry(
          id: '1',
          title: 'Item 1',
          author: 'An author',
          links: [catalogLink(href: 'https://source.test/1.epub')],
        ),
      ],
    );

  group('what a surface may construct', () {
    test('no file under the facet constructs an HTTP client', () {
      final offenders = <String>[];
      for (final file in Directory(
        'lib/src/catalog',
      ).listSync().whereType<File>()) {
        final source = file.readAsStringSync();
        if (source.contains('HttpClient(') ||
            source.contains('package:http/') ||
            source.contains('launchUrl(')) {
          offenders.add(file.path);
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'The catalog fetches through the injected CatalogSource and opens '
            'addresses through the services facet, never directly.',
      );
    });

    test('no chrome file declares a width of its own', () {
      final offenders = <String>[];
      final width = RegExp(r'(width|Width)\s*[:=]\s*\d{3,}');
      for (final file in Directory(
        'lib/src/catalog',
      ).listSync().whereType<File>()) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          if (width.hasMatch(line)) offenders.add('${file.path}:${i + 1}');
        }
      }

      expect(
        offenders,
        isEmpty,
        reason:
            'Every band, rail and pane width is the layout facet\'s. The '
            'catalog reads AdaptiveLayout and declares none.',
      );
    });
  });

  group('what a surface announces', () {
    testWidgets('one row says its own words once', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpChrome(
        tester,
        CatalogView(
          spec: browseSpec(source: openSource(), controllers: controllersFor()),
          chrome: (context, chrome, body) => body,
        ),
      );
      await tester.pumpAndSettle();

      final labels = semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byType(CatalogView)),
      );
      expect(
        labels.where((label) => label.contains('Item 1')).length,
        1,
        reason: 'A row is one node, not a title node and an author node.',
      );
      handle.dispose();
    });

    testWidgets('the trail reads before the list it is above', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpChrome(
        tester,
        CatalogView(
          spec: browseSpec(source: openSource(), controllers: controllersFor()),
          chrome: (context, chrome, body) => body,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CatalogWayInChip));
      await tester.pumpAndSettle();

      final labels = semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byType(CatalogView)),
      );
      final trail = labels.indexWhere((l) => l.contains('front page'));
      final row = labels.indexWhere((l) => l.contains('Item 1'));
      expect(trail, lessThan(row));
      handle.dispose();
    });

    testWidgets('a wide window reads rail, then grid', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpChrome(
        tester,
        CatalogView(
          spec: browseSpec(source: openSource(), controllers: controllersFor()),
          chrome: (context, chrome, body) => body,
        ),
        size: railWindow,
      );
      await tester.pumpAndSettle();

      final labels = semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byType(CatalogView)),
      );
      final rail = labels.indexWhere((l) => l.contains('Popular'));
      final row = labels.indexWhere((l) => l.contains('Item 1'));
      expect(rail, lessThan(row));
      handle.dispose();
    });
  });
}
