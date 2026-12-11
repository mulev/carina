import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The directory the host stages the shot contract and the fixtures into.
///
/// Inside the app's documents directory, never bundled: a demo collection has
/// no business in a release build, and `pubspec.yaml` lists none of it.
const String shotFixtureDirName = 'carina_shot_fixtures';

/// The staged fixture directory on the device.
///
/// Throws [StateError] when nothing was staged. A capture that silently ran
/// against an empty app would photograph empty screens and report a complete
/// run, so this fails loudly instead.
Future<Directory> shotFixtureRoot() async {
  final root = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/$shotFixtureDirName',
  );
  if (!root.existsSync()) {
    throw StateError(
      'No shot fixtures are staged at ${root.path}. Run the capture through '
      '`carina shots`, which stages them before it drives the app; this '
      'entrypoint is not meant to be run by hand.',
    );
  }
  return root;
}
