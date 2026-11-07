import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:test/test.dart';

void main() {
  test('the command is registered on the carina runner', () {
    expect(CarinaCommandRunner().commands.keys, contains('test'));
  });

  test('carina test knows the unit, native and integration suites', () {
    // The guard for the "parent without a subcommand" hazard: a parent with
    // nothing under it exits 64 on every invocation.
    expect(
      CarinaCommandRunner().commands['test']!.subcommands.keys,
      containsAll(['unit', 'native', 'integration']),
    );
  });
}
