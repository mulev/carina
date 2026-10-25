import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pinned_window.dart';

void main() {
  testWidgets('a pumped tree reports the pinned logical size', (tester) async {
    pinWindow(const Size(1024, 768));

    expect(await _pumpAndReadSize(tester), const Size(1024, 768));
  });

  testWidgets('a non-unit device pixel ratio still yields that size', (
    tester,
  ) async {
    pinWindow(const Size(390, 844), devicePixelRatio: 3);

    expect(await _pumpAndReadSize(tester), const Size(390, 844));
    expect(tester.view.physicalSize, const Size(1170, 2532));
  });

  // Runs after both cases above, so a missing tear-down shows up here.
  testWidgets('the harness default window is back for the next test', (
    tester,
  ) async {
    expect(await _pumpAndReadSize(tester), const Size(800, 600));
  });
}

/// The logical size a widget mounted by [tester] sees.
Future<Size> _pumpAndReadSize(WidgetTester tester) async {
  late Size size;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          size = MediaQuery.sizeOf(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return size;
}
