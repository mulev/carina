// Ported from the `properties` and `validateBytes` groups of
// fablum/test/core/models/supported_format_test.dart, cross-checked against
// komiro/test/core/models/supported_format_test.dart at the carina-donor tag.
// The assertions port; the format constants do not — those are the app's, and
// the kinds here are built inline for that reason.
import 'package:carina/items.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const zipPrefix = [0x50, 0x4B]; // PK
  const pdfPrefix = [0x25, 0x50, 0x44, 0x46]; // %PDF

  group('ItemKind', () {
    test('carries the id, display name and file facts the app declared', () {
      const kind = ItemKind(
        id: 'epub',
        displayName: 'EPUB',
        extensions: ['epub'],
        mimeTypes: ['application/epub+zip'],
        magicBytes: zipPrefix,
        icon: Icons.menu_book,
      );

      expect(kind.id, 'epub');
      expect(kind.displayName, 'EPUB');
      expect(kind.extensions, <String>['epub']);
      expect(kind.mimeTypes, <String>['application/epub+zip']);
      expect(kind.magicBytes, zipPrefix);
      expect(kind.icon, Icons.menu_book);
    });

    test('a non-file kind declares no extension, MIME type or bytes', () {
      const kind = ItemKind(id: 'succulent', displayName: 'Succulent');

      expect(kind.extensions, isEmpty);
      expect(kind.mimeTypes, isEmpty);
      expect(kind.magicBytes, isNull);
      expect(kind.icon, isNull);
    });

    test('the display name is the app\'s string, not a casing rule', () {
      const kind = ItemKind(id: 'audiobook', displayName: 'Hörbuch');

      expect(kind.displayName, 'Hörbuch');
      expect(kind.displayName, isNot(kind.id.toUpperCase()));
    });
  });

  group('matchesBytes', () {
    test('accepts anything when the kind declares no magic bytes', () {
      const kind = ItemKind(id: 'fb2', displayName: 'FB2', extensions: ['fb2']);

      expect(kind.matchesBytes(const [0x00]), isTrue);
      expect(kind.matchesBytes(const []), isTrue);
    });

    test('matches a declared prefix', () {
      const pdf = ItemKind(
        id: 'pdf',
        displayName: 'PDF',
        magicBytes: pdfPrefix,
      );
      const epub = ItemKind(
        id: 'epub',
        displayName: 'EPUB',
        magicBytes: zipPrefix,
      );

      expect(pdf.matchesBytes(pdfPrefix), isTrue);
      expect(epub.matchesBytes(const [0x50, 0x4B, 0x03, 0x04]), isTrue);
    });

    test('rejects a prefix from another kind', () {
      const pdf = ItemKind(
        id: 'pdf',
        displayName: 'PDF',
        magicBytes: pdfPrefix,
      );

      expect(pdf.matchesBytes(const [0x50, 0x4B, 0x00, 0x00]), isFalse);
    });

    test('rejects input shorter than the declared prefix', () {
      const pdf = ItemKind(
        id: 'pdf',
        displayName: 'PDF',
        magicBytes: pdfPrefix,
      );

      expect(pdf.matchesBytes(const [0x25]), isFalse);
      expect(pdf.matchesBytes(const []), isFalse);
    });
  });
}
