import 'package:carina_example/about_content.dart';
import 'package:carina_example/carina.g.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const names = {'de-AT': 'Garten AT', 'de': 'Garten'};
  const fallback = 'Fallback Garden';

  test('an exact BCP-47 tag wins over the bare language', () {
    expect(
      gardenDisplayName(
        const Locale('de', 'AT'),
        names: names,
        fallback: fallback,
      ),
      'Garten AT',
    );
  });

  test('a bare language answers a locale with no tag of its own', () {
    expect(
      gardenDisplayName(const Locale('de'), names: names, fallback: fallback),
      'Garten',
    );
    expect(
      gardenDisplayName(
        const Locale('de', 'CH'),
        names: names,
        fallback: fallback,
      ),
      'Garten',
    );
  });

  test('no match falls through to the fallback, not to an arbitrary entry', () {
    expect(
      gardenDisplayName(const Locale('fr'), names: names, fallback: fallback),
      fallback,
    );
  });

  test('the shipped defaults resolve to the generated app name', () {
    // example/carina.yaml declares `display_names: {}`, so every locale lands
    // on `app.display_name`.
    expect(gardenDisplayName(const Locale('en')), carinaAppName);
    expect(gardenDisplayName(const Locale('de', 'AT')), carinaAppName);
  });
}
