import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Re-encodes [source] as JPEG, resized down to [maxHeight] if it is taller.
///
/// Returns null when the bytes should be written exactly as received: they are
/// already JPEG, or no decoder recognises them. Callers treat null as "keep the
/// original bytes".
///
/// Half of carina's memory contract lives here. A PNG has to be unpacked whole
/// before it can be shrunk, so a size cap alone buys nothing for one; a JPEG is
/// unpacked small to begin with, which is why the conversion and the cap travel
/// together.
///
/// Pure Dart with no platform channel, so a caller on a `compute` isolate
/// reaches it.
Uint8List? jpegImageBytes(Uint8List source, {int maxHeight = 2048}) {
  if (source.length >= 3 &&
      source[0] == 0xFF &&
      source[1] == 0xD8 &&
      source[2] == 0xFF) {
    return null;
  }

  img.Image? image;
  try {
    image = img.decodeImage(source);
  } on Object catch (_) {
    // decodeImage probes every decoder, and several of them read past the end
    // of a short or truncated buffer instead of declining it. Bytes nothing can
    // read are written as received, same as a clean `null`.
    return null;
  }
  if (image == null) {
    return null;
  }

  if (image.hasPalette || image.numChannels < 3) {
    // encodeJpg and compositeImage read r/g/b straight off the pixel, and a
    // 1- or 2-channel pixel answers 0 for the channels it does not carry — so
    // a grayscale image would encode as (gray, 0, 0), a dark red one. convert
    // replicates luminance across the three channels. It also de-palettises,
    // which copyResize needs: it silently forces Interpolation.nearest for a
    // palette image and point-samples the downscale.
    image = image.convert(
      format: img.Format.uint8,
      numChannels: image.hasAlpha ? 4 : 3,
      // Only frame 0 is encoded; converting the rest of an animated GIF would
      // allocate a full-resolution RGB buffer per frame and throw it away.
      noAnimation: true,
    );
  }

  if (image.hasAlpha) {
    // JPEG has no alpha channel, and a transparent pixel's RGB is 0 — encoding
    // without this step paints the transparent regions black.
    final opaque = img.Image(width: image.width, height: image.height);
    img.fill(opaque, color: img.ColorRgb8(255, 255, 255));
    image = img.compositeImage(opaque, image);
  }

  if (image.height > maxHeight) {
    image = img.copyResize(
      image,
      height: maxHeight,
      interpolation: img.Interpolation.average,
    );
  }

  return img.encodeJpg(image, quality: 85);
}
