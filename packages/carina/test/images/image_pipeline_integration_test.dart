import 'dart:async';
import 'dart:io';

import 'package:carina/images.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../helpers/pinned_window.dart';
import 'image_fixtures.dart';

/// The memory contract end to end, in one scenario that fails if either half
/// regresses.
///
/// A 1600×2400 source — a printed page's worth of pixels — is stored, then
/// drawn into a 166 pt box on a 3× screen. What arrives in memory is 498 px
/// tall: the write side capped it at 2048, and the draw side unpacked it at the
/// size it is painted. Decoding the source whole is what cost the donor app
/// 22 MB per image.
void main() {
  late Directory docsDir;
  late File stored;

  setUp(() async {
    docsDir = await Directory.systemTemp.createTemp('image_pipeline_test');
    final relativePath = await saveImageBytes(
      bytes: pngBytes(width: 1600, height: 2400),
      appDocumentsPath: docsDir.path,
      stem: 'printed_page',
    );
    stored = File(p.join(docsDir.path, relativePath));
  });

  tearDown(() async {
    if (docsDir.existsSync()) await docsDir.delete(recursive: true);
  });

  /// Resolves [provider] and completes with its first frame.
  Future<ImageInfo> settle(ImageProvider<Object> provider) {
    final completer = Completer<ImageInfo>();
    provider
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener((image, _) {
            if (!completer.isCompleted) completer.complete(image);
          }),
        );
    return completer.future;
  }

  testWidgets('a 2400 px source drawn at 166 pt decodes 498 px tall', (
    tester,
  ) async {
    pinWindow(const Size(400, 900), devicePixelRatio: 3);
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();

    late int ceiling;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          ceiling = imageDecodePixels(context, 166);
          return const SizedBox.shrink();
        },
      ),
    );

    expect(ceiling, 498);
    // The provider is resolved here rather than pumped inside an `Image`: a
    // pumped Image starts its resolve in the fake-async zone, where the file
    // read never completes, and the `runAsync` resolve below then attaches to
    // that same pending cache entry and waits for it forever.
    final info = await tester.runAsync(
      () => settle(ResizeImage(FileImage(stored), height: ceiling)),
    );

    // Not 2400, the source's height, and not 2048, the stored artefact's.
    // round(1365 × 498 / 2048) = 332 on the other side.
    expect(info!.image.height, 498);
    expect(info.image.width, 332);
  });

  testWidgets('a second resolve of the same image adds no cache entry', (
    tester,
  ) async {
    pinWindow(const Size(400, 900), devicePixelRatio: 3);
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();

    late int ceiling;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          ceiling = imageDecodePixels(context, 166);
          return const SizedBox.shrink();
        },
      ),
    );

    await tester.runAsync(
      () => settle(ResizeImage(FileImage(stored), height: ceiling)),
    );
    final afterFirst = PaintingBinding.instance.imageCache.currentSize;

    // A fresh but equal provider: the key is the URL-free (file, policy,
    // height) tuple, so a reflow that rebuilds the widget must land on the
    // bitmap already decoded.
    await tester.runAsync(
      () => settle(ResizeImage(FileImage(stored), height: ceiling)),
    );

    expect(afterFirst, 1);
    expect(PaintingBinding.instance.imageCache.currentSize, afterFirst);
  });
}
