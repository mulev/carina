import 'dart:io';

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_path_provider.dart';

void main() {
  test('resolves the directory the host staged', () async {
    final documents = Directory.systemTemp.createTempSync('carina_shots_');
    addTearDown(() => documents.deleteSync(recursive: true));
    final staged = Directory('${documents.path}/$shotFixtureDirName')
      ..createSync();
    installFakePathProvider(documents.path);

    expect((await shotFixtureRoot()).path, staged.path);
  });

  test('fails loudly, naming the command that stages it', () async {
    final documents = Directory.systemTemp.createTempSync('carina_shots_');
    addTearDown(() => documents.deleteSync(recursive: true));
    installFakePathProvider(documents.path);

    await expectLater(
      shotFixtureRoot(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('carina shots'),
        ),
      ),
    );
  });
}
