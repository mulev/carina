import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/check_project.dart';

void main() {
  test('check is registered on the carina runner, with static under it', () {
    final runner = CarinaCommandRunner();

    expect(runner.commands.keys, contains('check'));
    expect(runner.commands['check']!.subcommands.keys, contains('static'));
  });

  test('with no --package the gate runs against --root itself', () async {
    final root = checkRoot();
    checkPackage(root, '.', pubspec: flutterPubspec);
    final host = checkHost();

    final run = await runCheck(['check', 'static', '--root', root], host.call);

    expect(run.code, 0, reason: run.out);
    expect(host.calls.first.workingDirectory, p.join(root, '.'));
    expect(host.argv.last, 'flutter analyze --fatal-infos --fatal-warnings');
  });

  test('--package repeated reaches both, in the order given', () async {
    final root = checkRoot();
    checkPackage(root, 'app', pubspec: flutterPubspec);
    checkPackage(root, 'tool', pubspec: dartPubspec);
    final host = checkHost();

    final run = await runCheck([
      'check',
      'static',
      '--root',
      root,
      '--package',
      'app',
      '--package',
      'tool',
    ], host.call);

    expect(run.code, 0, reason: run.out);
    expect(host.calls.map((call) => call.workingDirectory), [
      p.join(root, 'app'),
      p.join(root, 'app'),
      p.join(root, 'app'),
      p.join(root, 'tool'),
      p.join(root, 'tool'),
      p.join(root, 'tool'),
    ]);
  });

  test('a tool reporting a difference exits 1', () async {
    final root = checkRoot();
    checkPackage(root, '.', pubspec: dartPubspec);

    final run = await runCheck([
      'check',
      'static',
      '--root',
      root,
    ], checkHost(formatExit: 1).call);

    expect(run.code, 1);
  });

  test('a package that is not there exits 2', () async {
    final root = checkRoot();

    final run = await runCheck([
      'check',
      'static',
      '--root',
      root,
      '--package',
      'nope',
    ], checkHost().call);

    expect(run.code, 2);
    expect(run.out, contains('nope'));
  });
}
