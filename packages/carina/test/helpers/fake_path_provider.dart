import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// Points `getApplicationDocumentsDirectory()` at [path] for the rest of the
/// current test, restoring the previous platform afterwards.
///
/// Anything that resolves a stored file against the documents directory needs
/// this, and so does anything that merely sits downstream of it: the real
/// plugin answers over a platform channel, and that channel never answers
/// inside a pumped test's fake clock, so a suite without this hangs rather than
/// fails.
void installFakePathProvider([String path = '/app/docs']) {
  final original = PathProviderPlatform.instance;
  PathProviderPlatform.instance = _InMemoryPathProvider(path);
  addTearDown(() => PathProviderPlatform.instance = original);
}

class _InMemoryPathProvider extends PathProviderPlatform {
  _InMemoryPathProvider(this.applicationDocumentsPath);

  final String applicationDocumentsPath;

  @override
  Future<String?> getApplicationDocumentsPath() async =>
      applicationDocumentsPath;
}
