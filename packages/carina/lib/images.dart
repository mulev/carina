/// Carina's image pipeline: bytes in, bounded bitmaps out.
///
/// Two halves of one memory contract. On the write side [jpegImageBytes] and
/// [saveImageBytes] store a JPEG capped in height, so the artefact on disk can
/// be unpacked incrementally. On the draw side [imageDecodePixels] turns a
/// constant logical extent into the ceiling a caller hands `ResizeImage` or
/// `cacheHeight`, so an image is unpacked at the size it is actually drawn.
library;

export 'src/images/image_color_cache.dart';
export 'src/images/image_decode_ceiling.dart';
export 'src/images/image_file_store.dart';
export 'src/images/image_size_floor.dart';
export 'src/images/jpeg_image_bytes.dart';
export 'src/images/remote_image.dart';
export 'src/images/remote_image_cache.dart';
