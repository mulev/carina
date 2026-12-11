import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../images/image_fixtures.dart';

/// What the row does with the size rule: an icon-sized `data:` cover is not
/// drawn. The rule itself lives in `lib/src/images/image_size_floor.dart` and
/// is pinned by `test/images/image_size_floor_test.dart`.
///
/// The donor read its icon payload out of a recorded catalog body; carina
/// generates one instead, which is the fixture convention the `images` facet
/// set — a generated fixture states its own dimensions, and that is what this
/// assertion is about.
void main() {
  testWidgets('an icon-sized data URI draws the generated art', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Center(
            child: ItemRowCover(
              title: 'Ulysses',
              cover: CoverSource.network(iconPngDataUri()),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    expect(find.byType(GeneratedCoverArt), findsOneWidget);
  });

  testWidgets('a cover-sized data URI is drawn', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Center(
            child: ItemRowCover(
              title: 'Ulysses',
              cover: CoverSource.network(coverJpegDataUri()),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
  });
}
