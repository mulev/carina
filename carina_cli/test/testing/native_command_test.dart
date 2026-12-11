import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/native_project.dart';
import '../helpers/testing_project.dart';

void main() {
  test('both branches skipped exits 0', () async {
    final app = appWithTests();

    final run = await runCarinaTest([
      'test',
      'native',
      '--skip-android',
      '--skip-ios',
      '--root',
      app.root,
    ], nativeHost().call);

    expect(run.code, 0, reason: run.out);
  });

  test('a green Android branch exits 0 and defaults to --no-rerun', () async {
    final app = withGradleWrapper(appWithTests());
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final run = await runCarinaTest([
      'test',
      'native',
      '--skip-ios',
      '--java-home',
      jdk,
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 0, reason: run.out);
    final gradle = host.calls.last;
    expect(gradle.arguments, [':app:testDebugUnitTest', '--console=plain']);
    expect(gradle.environment, {'JAVA_HOME': jdk});
  });

  test(
    '--rerun and --no-rerun both parse, and --rerun reaches Gradle',
    () async {
      final app = withGradleWrapper(appWithTests());
      final jdk = jdkHome();
      final rerun = nativeHost(jdk: jdk);
      final plain = nativeHost(jdk: jdk);

      final forced = await runCarinaTest([
        'test',
        'native',
        '--skip-ios',
        '--rerun',
        '--java-home',
        jdk,
        '--root',
        app.root,
      ], rerun.call);
      final defaulted = await runCarinaTest([
        'test',
        'native',
        '--skip-ios',
        '--no-rerun',
        '--java-home',
        jdk,
        '--root',
        app.root,
      ], plain.call);

      expect(forced.code, 0, reason: forced.out);
      expect(defaulted.code, 0, reason: defaulted.out);
      // The clean is the prelude, so it is the first Gradle call of a
      // `--rerun`, and the task is the last. `--no-rerun` makes only one.
      final forcedGradle = rerun.calls
          .where((call) => p.basename(call.executable) == 'gradlew')
          .toList();
      expect(forcedGradle, hasLength(2));
      expect(forcedGradle.first.arguments, ['clean', '--console=plain']);
      expect(forcedGradle.last.arguments.first, ':app:testDebugUnitTest');
      expect(
        plain.calls.where((call) => p.basename(call.executable) == 'gradlew'),
        hasLength(1),
      );
      expect(plain.calls.last.arguments.first, ':app:testDebugUnitTest');
    },
  );

  test('the task comes from tests.gradle_unit_task', () async {
    final app = withGradleWrapper(
      appWithTests(
        tests: 'tests:\n  gradle_unit_task: ":app:testProdDebugUnitTest"',
      ),
    );
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    await runCarinaTest([
      'test',
      'native',
      '--skip-ios',
      '--java-home',
      jdk,
      '--root',
      app.root,
    ], host.call);

    expect(host.calls.last.arguments.first, ':app:testProdDebugUnitTest');
  });

  test('--verbose and --parallel are accepted', () async {
    final app = withGradleWrapper(appWithTests());
    final jdk = jdkHome();

    final run = await runCarinaTest([
      'test',
      'native',
      '--skip-ios',
      '--verbose',
      '--parallel',
      '--java-home',
      jdk,
      '--root',
      app.root,
    ], nativeHost(jdk: jdk).call);

    expect(run.code, 0, reason: run.out);
    expect(run.out, contains('BUILD SUCCESSFUL in 3s'));
  });

  test('a failing branch exits 1', () async {
    final app = withGradleWrapper(appWithTests());
    final jdk = jdkHome();

    final run = await runCarinaTest([
      'test',
      'native',
      '--skip-ios',
      '--java-home',
      jdk,
      '--root',
      app.root,
    ], nativeHost(jdk: jdk, gradle: 1).call);

    expect(run.code, 1);
  });

  test('an environment failure exits 1, not 0', () async {
    // No Gradle wrapper and no skip flag: the suite was asked for and could
    // not run, which is the silent pass this command exists to make
    // impossible.
    final app = appWithTests();

    final run = await runCarinaTest([
      'test',
      'native',
      '--skip-ios',
      '--root',
      app.root,
    ], nativeHost().call);

    expect(run.code, 1);
    expect(run.out, contains('--skip-android'));
  });

  test('a root with no carina.yaml is a usage error', () async {
    final root = Directory.systemTemp.createTempSync('carina_no_yaml_');
    addTearDown(() => root.deleteSync(recursive: true));
    final host = nativeHost();

    final run = await runCarinaTest([
      'test',
      'native',
      '--root',
      root.path,
    ], host.call);

    expect(run.code, 2);
    expect(run.out, contains(root.path));
    expect(host.calls, isEmpty);
  });

  test(
    'a carina.yaml carina cannot read exits 2 and prints one line',
    () async {
      final app = appWithTests(tests: 'tests:\n  exclude_tag: [capture]');

      final run = await runCarinaTest([
        'test',
        'native',
        '--root',
        app.root,
      ], nativeHost().call);

      expect(run.code, 2);
      expect(run.out.trim().split('\n'), hasLength(1));
      expect(run.out, contains('exclude_tag'));
    },
  );

  test('--ios-device with no value is a usage error, not a loop', () async {
    final app = appWithTests();

    // `bin/carina.dart` turns this into exit 64; the command's own job is to
    // raise it rather than read an empty udid.
    await expectLater(
      runCarinaTest([
        'test',
        'native',
        '--root',
        app.root,
        '--ios-device',
      ], nativeHost().call),
      throwsA(isA<UsageException>()),
    );
  });

  test('an interrupt kills the Gradle child and exits 130', () async {
    final app = withGradleWrapper(appWithTests());
    final jdk = jdkHome();
    final signals = StreamController<ProcessSignal>();
    addTearDown(signals.close);
    final starter = nativeHost(jdk: jdk, gradleExit: Completer<int>().future);

    final run = startCarinaTest(
      ['test', 'native', '--skip-ios', '--java-home', jdk, '--root', app.root],
      starter.call,
      signals.stream,
    );
    while (!starter.calls.any(
      (call) => p.basename(call.executable) == 'gradlew',
    )) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
    signals.add(ProcessSignal.sigint);

    expect(await run.code, 130);
    // Found by its argv, not by position: the kill walk spawns a `pgrep` of
    // its own.
    final hung = starter.calls.indexWhere(
      (call) => p.basename(call.executable) == 'gradlew',
    );
    expect(starter.started[hung].killedWith, isNotNull);
  });
}
