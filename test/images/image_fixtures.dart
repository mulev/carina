import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Byte fixtures for the image suites, generated rather than recorded.
///
/// The donor suites read bodies out of a recorded catalog archive, which cannot
/// come to carina: the archive's reader drags a feed parser and two services
/// with it. `package:image` is already a dependency of this facet, so the
/// fixtures are generated here instead — and a generated fixture states its own
/// dimensions, which is what every assertion against it is about.

/// A PNG of exactly [width]×[height], filled so it survives a JPEG round trip.
Uint8List pngBytes({required int width, required int height}) =>
    img.encodePng(_filled(width: width, height: height));

/// A JPEG of exactly [width]×[height].
Uint8List jpegBytes({required int width, required int height}) =>
    img.encodeJpg(_filled(width: width, height: height), quality: 85);

/// A 22×22 PNG as a `data:` URI — the icon shape a feed attaches to every row.
String iconPngDataUri() =>
    _dataUri('image/png', pngBytes(width: 22, height: 22));

/// A 200×300 JPEG as a `data:` URI — artwork, above the size floor.
String coverJpegDataUri() =>
    _dataUri('image/jpeg', jpegBytes(width: 200, height: 300));

img.Image _filled({required int width, required int height}) => img.fill(
  img.Image(width: width, height: height),
  color: img.ColorRgb8(120, 80, 40),
);

String _dataUri(String mimeType, Uint8List bytes) =>
    'data:$mimeType;base64,${base64Encode(bytes)}';
