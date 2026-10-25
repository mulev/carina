// Ported from the fromExtension, fromDottedExtension, fromMimeType and
// extension-aggregation groups of fablum's supported_format_test.dart. The
// assertions port verbatim modulo vocabulary; the format values do not, so
// every case builds its registry from the donor fixtures instead of reading a
// list carina owns.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';

void main() {
  group('byId', () {
    test('resolves a declared kind', () {
      expect(fablumKinds.byId('epub'), epubKind);
      expect(komiroKinds.byId('divina'), divinaKind);
    });

    test('returns null for an id no declared kind carries', () {
      expect(fablumKinds.byId('cbz'), isNull);
      expect(gardenKinds.byId('epub'), isNull);
    });
  });

  group('fromExtension', () {
    test('resolves a declared extension', () {
      expect(fablumKinds.fromExtension('epub'), epubKind);
      expect(fablumKinds.fromExtension('pdf'), pdfKind);
      expect(fablumKinds.fromExtension('audiobook'), audiobookKind);
      expect(fablumKinds.fromExtension('lcpa'), audiobookKind);
    });

    test('is case-insensitive', () {
      expect(fablumKinds.fromExtension('EPUB'), epubKind);
      expect(fablumKinds.fromExtension('PDF'), pdfKind);
    });

    test('returns null for an extension no declared kind claims', () {
      expect(fablumKinds.fromExtension('cbz'), isNull);
      expect(fablumKinds.fromExtension('divina'), isNull);
      expect(fablumKinds.fromExtension('fb2'), isNull);
      expect(fablumKinds.fromExtension('djvu'), isNull);
      expect(fablumKinds.fromExtension('unknown'), isNull);
    });

    test('a registry of non-file kinds resolves nothing', () {
      expect(gardenKinds.fromExtension('epub'), isNull);
      expect(gardenKinds.fromExtension('succulent'), isNull);
    });
  });

  group('fromDottedExtension', () {
    test('resolves a dotted extension', () {
      expect(fablumKinds.fromDottedExtension('.epub'), epubKind);
      expect(fablumKinds.fromDottedExtension('.pdf'), pdfKind);
    });

    test('returns null when the dot is missing', () {
      expect(fablumKinds.fromDottedExtension('epub'), isNull);
    });

    test('returns null for an undeclared extension', () {
      expect(fablumKinds.fromDottedExtension('.txt'), isNull);
    });
  });

  group('fromMimeType', () {
    test('resolves every MIME type a kind declares', () {
      expect(fablumKinds.fromMimeType('application/epub+zip'), epubKind);
      expect(fablumKinds.fromMimeType('application/epub3+zip'), epubKind);
      expect(
        fablumKinds.fromMimeType('application/oebps-package+xml'),
        epubKind,
      );
      expect(fablumKinds.fromMimeType('application/pdf'), pdfKind);
      expect(
        fablumKinds.fromMimeType('application/audiobook+json'),
        audiobookKind,
      );
    });

    test('matches by containment, so published parameters still resolve', () {
      expect(
        fablumKinds.fromMimeType('application/epub+zip;profile=opds-1.2'),
        epubKind,
      );
    });

    test('is case-insensitive', () {
      expect(fablumKinds.fromMimeType('APPLICATION/EPUB+ZIP'), epubKind);
    });

    test('returns null for a MIME type outside the registry', () {
      expect(fablumKinds.fromMimeType('text/plain'), isNull);
      expect(fablumKinds.fromMimeType('application/vnd.comicbook+zip'), isNull);
    });
  });

  group('aggregation', () {
    test('extensions gathers every declared extension, undotted', () {
      expect(fablumKinds.extensions, <String>[
        'epub',
        'pdf',
        'audiobook',
        'lcpa',
      ]);
      expect(gardenKinds.extensions, isEmpty);
    });

    test('dottedExtensions dots them and de-duplicates', () {
      expect(
        komiroKinds.dottedExtensions,
        unorderedEquals(<String>['.epub', '.pdf', '.cbz', '.divina']),
      );
      expect(
        const ItemKindRegistry([epubKind, epubKind]).dottedExtensions,
        <String>{'.epub'},
      );
    });
  });

  test('two apps answer the same query differently — the divergence', () {
    expect(fablumKinds.fromExtension('cbz'), isNull);
    expect(komiroKinds.fromExtension('cbz'), cbzKind);
    expect(fablumKinds.fromExtension('audiobook'), audiobookKind);
    expect(komiroKinds.fromExtension('audiobook'), isNull);
  });
}
