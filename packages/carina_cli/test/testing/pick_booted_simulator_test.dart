import 'package:carina_cli/src/testing/xctest_suite.dart';
import 'package:test/test.dart';

import '../helpers/ios_project.dart';
import '../helpers/recording_process_starter.dart';

void main() {
  const second = 'B1C2D3E4-0000-0000-0000-000000000002';
  RecordingProcessStarter twoBooted() => iosHost(
    devices: [
      deviceRow(id: iosSimulator, emulator: true),
      deviceRow(id: second, emulator: true),
    ],
    states: {iosSimulator: 'Booted', second: 'Booted'},
  );

  test('with a terminal, several booted simulators are asked about', () async {
    final questions = <String>[];

    final picked = await pickBootedSimulator(
      app: iosApp(),
      starter: twoBooted().call,
      interactive: true,
      ask: (question) {
        questions.add(question);
        return '2';
      },
    );

    expect(questions, hasLength(1));
    expect(picked, second);
  });

  test('without a terminal, the first is taken unasked', () async {
    final picked = await pickBootedSimulator(
      app: iosApp(),
      starter: twoBooted().call,
      interactive: false,
      ask: (_) => fail('asked with no terminal'),
    );

    expect(picked, iosSimulator);
  });

  test('an unreadable device list leaves the choice to the branch', () async {
    final picked = await pickBootedSimulator(
      app: iosApp(),
      starter: iosHost(scan: 1).call,
      interactive: true,
    );

    expect(picked, isNull);
  });
}
