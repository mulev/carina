// Imports nothing but the facet barrel: if a symbol below needs a lib/src
// path to reach, the barrel does not publish the surface it claims to.
import 'package:carina/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the barrel publishes the l10n surface', () {
    expect(CarinaLocalizations.supportedLocales, hasLength(51));
    expect(shortLanguageLabel('pt-BR'), 'PT');

    final override = CarinaLocalizationsOverride((locale, base) => base);
    expect(override.isSupported(const Locale('en')), isTrue);
  });

  testWidgets('the context accessor is reachable from the barrel', (
    tester,
  ) async {
    late String retry;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          retry = context.carinaL10n.commonRetry;
          return const SizedBox.shrink();
        },
      ),
    );

    expect(retry, 'Retry');
  });
}
