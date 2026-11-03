import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the host app's own helper.
///
/// `colors` is the most common `BuildContext` getter in Flutter codebases,
/// `shadows` is not far behind, and Dart reports a name carina shares with
/// one of them at every call site, never at the declaration — so this file
/// reads all four getters below rather than only declaring the rival.
extension HostAppContextX on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;

  List<BoxShadow> get shadows => const <BoxShadow>[];
}

void main() {
  testWidgets('carina theme getters coexist with an app-level colors and '
      'shadows extension', (tester) async {
    late CarinaColorScheme carinaPalette;
    late CarinaShadowScheme carinaShadowSet;
    late ColorScheme appPalette;
    late List<BoxShadow> appShadows;

    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Builder(
          builder: (context) {
            carinaPalette = context.carinaColors;
            carinaShadowSet = context.carinaShadows;
            appPalette = context.colors;
            appShadows = context.shadows;
            return const SizedBox();
          },
        ),
      ),
    );

    // The carina values are the runtime check. The app-side reads are the
    // regression surface: before the rename they did not compile at all.
    expect(carinaPalette, CarinaColorScheme.light);
    expect(carinaShadowSet, CarinaShadowScheme.light);
    expect(appPalette, CarinaTheme.light().colorScheme);
    expect(appShadows, isEmpty);
  });
}
