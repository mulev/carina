import 'dart:async';
import 'dart:ui' as ui;

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pumpUntilShotReady returns once the condition holds', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    var ready = false;
    Timer(const Duration(milliseconds: 300), () => ready = true);

    await pumpUntilShotReady(tester, () => ready, description: 'ready');

    expect(ready, isTrue);
  });

  testWidgets('pumpUntilShotReady times out naming what it waited for', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());

    Object? thrown;
    try {
      await pumpUntilShotReady(
        tester,
        () => false,
        description: 'the app switched to de',
        timeout: const Duration(milliseconds: 300),
      );
    } on StateError catch (error) {
      thrown = error;
    }

    expect(
      thrown,
      isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('the app switched to de'),
      ),
    );
  });

  testWidgets('pumpUntilImagesReady returns only once pixels are decoded', (
    tester,
  ) async {
    // Decoding needs real async, which the pumped clock does not give it.
    final decoded = (await tester.runAsync(createTestImage))!;
    final image = ValueNotifier<ui.Image?>(null);
    addTearDown(image.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<ui.Image?>(
        valueListenable: image,
        builder: (context, value, child) => RawImage(image: value),
      ),
    );
    Timer(const Duration(milliseconds: 300), () => image.value = decoded);

    await pumpUntilImagesReady(tester);

    expect(
      tester.widget<RawImage>(find.byType(RawImage)).image,
      isNotNull,
      reason: 'it returned before the image had pixels',
    );
  });

  testWidgets('pumpUntilImagesReady times out on an image that never loads', (
    tester,
  ) async {
    await tester.pumpWidget(const RawImage());

    Object? thrown;
    try {
      await pumpUntilImagesReady(
        tester,
        timeout: const Duration(milliseconds: 300),
      );
    } on StateError catch (error) {
      thrown = error;
    }

    expect(thrown, isA<StateError>());
  });

  testWidgets('dismissKeyboardForShot waits out the platform slide-out', (
    tester,
  ) async {
    final insets = ValueNotifier<double>(320);
    addTearDown(insets.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<double>(
        valueListenable: insets,
        builder: (context, value, child) => MediaQuery(
          data: MediaQueryData(viewInsets: EdgeInsets.only(bottom: value)),
          child: const SizedBox(key: Key('host')),
        ),
      ),
    );
    Timer(const Duration(milliseconds: 200), () => insets.value = 0);
    var slideOutElapsed = false;
    Timer(const Duration(milliseconds: 890), () => slideOutElapsed = true);

    await dismissKeyboardForShot(tester, find.byKey(const Key('host')));

    expect(
      slideOutElapsed,
      isTrue,
      reason: 'it returned the instant the insets cleared',
    );
  });
}
