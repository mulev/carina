import 'package:carina/design_system.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{{app_name}}}/collection_screen.dart';
import 'package:{{{app_name}}}/l10n/app_localizations.dart';

void main() {
  testWidgets('the collection screen mounts with the app title', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        localizationsDelegates: const [
          FallbackMaterialLocalizationsDelegate(),
          FallbackCupertinoLocalizationsDelegate(),
          ...CarinaLocalizations.localizationsDelegates,
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const {{{item_label}}}CollectionScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('{{{display_name}}}'), findsOneWidget);
  });
}
