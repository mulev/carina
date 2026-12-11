import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'jpeg_image_bytes.dart';

/// Directory, relative to the app documents directory, that holds stored
/// images.
///
/// The default is the layout both donor apps already have on disk, which is
/// why the symbol is generic and the value is not: a store that resolves a
/// recorded relative path has to keep reading the directory it wrote. An app
/// with another layout passes `directory:`.
const String defaultImageDirName = 'covers';

/// `{millisecondsSinceEpoch}_{label}` — the stem that keeps a re-import from
/// overwriting the image of the copy already in the collection.
String timestampedImageStem(String label) =>
    '${DateTime.now().millisecondsSinceEpoch}_$label';

/// Writes [bytes] as `{directory}/{stem}.jpg` inside [appDocumentsPath] and
/// returns that relative path.
///
/// The bytes are normalised to JPEG by [jpegImageBytes] first, so the `.jpg`
/// extension is accurate rather than aspirational. Bytes that are already JPEG,
/// and bytes no decoder recognises, are written exactly as received.
///
/// Takes the documents path as a string and calls no plugin on purpose:
/// callers run this on a `compute` isolate, which has no platform channel.
/// `package:image` is pure Dart, so it works there too. Callers own their own
/// guards — an empty [bytes] writes an empty file here, because whether that is
/// an error depends on the format.
Future<String> saveImageBytes({
  required List<int> bytes,
  required String appDocumentsPath,
  required String stem,
  String directory = defaultImageDirName,
}) async {
  final source = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  final relativePath = p.join(directory, '$stem.jpg');
  final file = File(p.join(appDocumentsPath, relativePath));
  await file.parent.create(recursive: true);
  await file.writeAsBytes(jpegImageBytes(source) ?? source);
  return relativePath;
}
