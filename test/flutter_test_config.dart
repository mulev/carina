import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pins every unit test to English.
///
/// A test that registers `CarinaLocalizations.localizationsDelegates` resolves
/// its strings against the platform locale, which under `flutter test` is the
/// host machine's own locale. English assertions would then pass here and fail
/// on a Russian laptop — or resolve to Arabic, the first supported locale, on
/// a CI container that reports no locale at all. A test that needs another
/// language passes `locale:` to its own app; that always wins over this.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher
    ..localeTestValue = const Locale('en')
    ..localesTestValue = const <Locale>[Locale('en')];

  await testMain();
}
