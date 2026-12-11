// Where a cover comes from, as a closed set. fablum tests this only through
// the widget (test/design_system/components/cards/entry_card_cover_test.dart),
// which cannot port because it drags the widget tree in, so the variants are
// asserted directly here.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

/// The renderer's decision, as a word — the shape Phase 16's card will take.
String describe(CoverSource? source) => switch (source) {
  null => 'none',
  FileCover(:final path) => 'file:$path',
  AssetCover(:final path) => 'asset:$path',
  NetworkCover(:final url) => 'network:$url',
  GeneratedCover() => 'generated',
};

void main() {
  group('CoverSource', () {
    test('a switch matches every variant with no default arm', () {
      const sources = <CoverSource?>[
        null,
        CoverSource.file('/covers/a.jpg'),
        CoverSource.asset('assets/covers/b.jpg'),
        CoverSource.network('https://example.org/c.jpg'),
        CoverSource.generated(),
      ];

      expect(sources.map(describe).toList(), <String>[
        'none',
        'file:/covers/a.jpg',
        'asset:assets/covers/b.jpg',
        'network:https://example.org/c.jpg',
        'generated',
      ]);
    });

    test('the three payload variants are distinct types', () {
      const file = CoverSource.file('a');
      const asset = CoverSource.asset('a');
      const network = CoverSource.network('a');

      expect(file, isA<FileCover>());
      expect(asset, isA<AssetCover>());
      expect(network, isA<NetworkCover>());
      expect(file, isNot(isA<AssetCover>()));
      expect(asset, isNot(isA<NetworkCover>()));
      expect(network, isNot(isA<FileCover>()));
    });

    test('each factory is the subtype it redirects to', () {
      expect(
        identical(const CoverSource.file('a'), const FileCover('a')),
        isTrue,
      );
      expect(
        identical(const CoverSource.asset('a'), const AssetCover('a')),
        isTrue,
      );
      expect(
        identical(const CoverSource.network('a'), const NetworkCover('a')),
        isTrue,
      );
      expect(
        identical(const CoverSource.generated(), const GeneratedCover()),
        isTrue,
      );
    });

    test('GeneratedCover carries no payload and is const-identical', () {
      expect(identical(const GeneratedCover(), const GeneratedCover()), isTrue);
    });

    test('a null source is no cover, which is not generated art', () {
      const CoverSource? none = null;

      expect(describe(none), 'none');
      expect(describe(const GeneratedCover()), 'generated');
      expect(none, isNot(const GeneratedCover()));
    });

    test(
      'a data URI rides in NetworkCover, as the donor already carries it',
      () {
        const dataUri = CoverSource.network(
          'data:image/png;base64,iVBORw0KGgo=',
        );

        expect(describe(dataUri), startsWith('network:data:image/png'));
      },
    );
  });
}
