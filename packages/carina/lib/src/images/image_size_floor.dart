import 'dart:typed_data';

/// The smallest side a `data:` image may have and still be artwork rather than
/// an icon a feed attached to every row.
///
/// Twice the design system's 24-point icon size, and far below the smallest
/// real image a catalog is likely to carry.
const int imageSizeFloor = 48;

/// False when [bytes] decode to an image below [imageSizeFloor] on either side.
///
/// Header only — nothing is decoded. Only images whose bytes are already in
/// hand are judged: an image fetched over the network is drawn as it always
/// was, because fetching one to measure it would cost the request this rule
/// exists to save. Bytes this cannot measure pass: the rule catches icons, it
/// does not withhold art.
bool isAboveSizeFloor(Uint8List bytes) {
  final size = _pixelSize(bytes);
  if (size == null) return true;
  return size.$1 >= imageSizeFloor && size.$2 >= imageSizeFloor;
}

/// (width, height) read out of a PNG or JPEG header, or null for anything
/// else. Header only — nothing is decoded.
(int, int)? _pixelSize(Uint8List bytes) {
  if (bytes.length > 24 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return (_be32(bytes, 16), _be32(bytes, 20));
  }
  if (bytes.length > 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    // Walk the segment chain to the frame header, which carries the size.
    var i = 2;
    while (i + 9 < bytes.length && bytes[i] == 0xFF) {
      final marker = bytes[i + 1];
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) {
        return (
          (bytes[i + 7] << 8) | bytes[i + 8],
          (bytes[i + 5] << 8) | bytes[i + 6],
        );
      }
      i += 2 + ((bytes[i + 2] << 8) | bytes[i + 3]);
    }
  }
  return null;
}

int _be32(Uint8List bytes, int at) =>
    (bytes[at] << 24) |
    (bytes[at + 1] << 16) |
    (bytes[at + 2] << 8) |
    bytes[at + 3];
