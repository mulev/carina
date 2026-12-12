import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [child] inside a carina-themed [MaterialApp] at [brightness].
///
/// Returns a key whose `currentContext` is a fresh [BuildContext] below the
/// theme — read it at each call site rather than holding a context across an
/// async gap, which is what `use_build_context_synchronously` objects to.
///
/// [overrides] goes to the theme unchanged, so a test can mount the same tree
/// an app with its own tokens would get.
Future<GlobalKey<ScaffoldState>> pumpCarinaApp(
  WidgetTester tester, {
  Widget child = const SizedBox(),
  Brightness brightness = Brightness.light,
  CarinaThemeOverrides overrides = CarinaThemeOverrides.none,
}) async {
  final key = GlobalKey<ScaffoldState>();
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark
          ? CarinaTheme.dark(overrides: overrides)
          : CarinaTheme.light(overrides: overrides),
      home: Scaffold(key: key, body: child),
    ),
  );
  await tester.pump();
  return key;
}
