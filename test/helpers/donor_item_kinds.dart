import 'package:carina/items.dart';
import 'package:flutter/material.dart' show Icons;

// The kind lists carina's own suites assert against, held in one place.
//
// `fablumKinds` and `komiroKinds` are the two donors' `SupportedFormat.all`
// literals as they stand today — `[epub, pdf, audiobook]` against
// `[epub, pdf, cbz, divina]`. They disagree, which is the whole argument for
// the registry: carina cannot ship either list. `gardenKinds` is the non-file
// app, which declares no extension, MIME type or magic byte at all.

/// EPUB, as both donors declare it.
const epubKind = ItemKind(
  id: 'epub',
  displayName: 'EPUB',
  extensions: ['epub'],
  mimeTypes: [
    'application/epub+zip',
    'application/epub3+zip',
    'application/oebps-package+xml',
  ],
  magicBytes: [0x50, 0x4B], // ZIP (PK)
  icon: Icons.menu_book,
);

/// PDF, as both donors declare it.
const pdfKind = ItemKind(
  id: 'pdf',
  displayName: 'PDF',
  extensions: ['pdf'],
  mimeTypes: ['application/pdf'],
  magicBytes: [0x25, 0x50, 0x44, 0x46], // %PDF
  icon: Icons.picture_as_pdf,
);

/// Audiobook, which only fablum declares.
const audiobookKind = ItemKind(
  id: 'audiobook',
  displayName: 'Audiobook',
  extensions: ['audiobook', 'lcpa'],
  mimeTypes: ['application/audiobook+zip', 'application/audiobook+json'],
  magicBytes: [0x50, 0x4B], // ZIP (PK) for .audiobook
  icon: Icons.headphones,
);

/// Comic book archive, which only komiro declares.
const cbzKind = ItemKind(
  id: 'cbz',
  displayName: 'CBZ',
  extensions: ['cbz'],
  mimeTypes: ['application/vnd.comicbook+zip'],
  magicBytes: [0x50, 0x4B], // ZIP (PK)
  icon: Icons.auto_stories,
);

/// Divina, which only komiro declares.
const divinaKind = ItemKind(
  id: 'divina',
  displayName: 'Divina',
  extensions: ['divina'],
  mimeTypes: ['application/divina+zip', 'application/divina+json'],
  magicBytes: [0x50, 0x4B], // ZIP (PK)
  icon: Icons.photo_library,
);

/// fablum's three importable kinds.
const fablumKinds = ItemKindRegistry([epubKind, pdfKind, audiobookKind]);

/// komiro's four importable kinds, at the `carina-donor` tag.
const komiroKinds = ItemKindRegistry([epubKind, pdfKind, cbzKind, divinaKind]);

/// A succulent, in the garden app that has no files at all.
const succulentKind = ItemKind(
  id: 'succulent',
  displayName: 'Succulent',
  icon: Icons.spa,
);

/// A fern.
const fernKind = ItemKind(id: 'fern', displayName: 'Fern', icon: Icons.grass);

/// A tree.
const treeKind = ItemKind(id: 'tree', displayName: 'Tree', icon: Icons.park);

/// The garden app's kinds: three, none of them a file.
const gardenKinds = ItemKindRegistry([succulentKind, fernKind, treeKind]);
