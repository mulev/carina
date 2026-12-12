import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:carina_example/catalog_screen.dart';
import 'package:carina_example/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A source whose one answer this file writes, the way carina's own catalog
/// suites fake one (`carina/test/catalog/catalog_feed_builders.dart`).
///
/// [catalogFrontPage] is a real address, so the screen must browse this
/// instead: a test that let the OPDS reader out would be asserting on the
/// network rather than on who disposes the controllers.
class _FakeCatalogSource implements CatalogSource {
  @override
  Future<CatalogFeed> fetch(
    Uri address, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) async =>
      const CatalogFeed(id: 'front', title: 'A source', entries: [], links: []);

  @override
  Future<CatalogFeed> search(
    String terms, {
    required CatalogCapabilities caps,
  }) => fetch(Uri.parse(catalogFrontPage));

  @override
  Future<CatalogCapabilities> probe(Uri root) async =>
      CatalogCapabilities.stranger;
}

void main() {
  testWidgets('the catalog screen pops without disposing twice', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        // The catalog chrome reads carina's own theme extensions; a bare
        // MaterialApp theme throws before the pop under test.
        theme: CarinaTheme.light(),
        localizationsDelegates: const [
          FallbackMaterialLocalizationsDelegate(),
          FallbackCupertinoLocalizationsDelegate(),
          ...CarinaLocalizations.localizationsDelegates,
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SizedBox.shrink(),
      ),
    );

    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (context) => CatalogScreen(source: _FakeCatalogSource()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
