import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/l10n_config.dart';
import 'package:test/test.dart';

/// `dart test` runs from the package root, so `../carina` is the carina
/// package at `packages/carina` — the same tree every other `carina l10n` run
/// in this repo targets.
void main() {
  final config = L10nConfig.load(TargetApp.at('../carina'));

  test('carina_l10n.yaml carries carina own review prose', () {
    expect(config.product, "Carina's framework UI strings");
    expect(config.register, 'consumer app');
    expect(config.keepUntranslated, ['Carina', 'URL', 'PIN']);
    expect(
      config.genericityRule,
      'These are framework strings shared by every app built on Carina. They '
      'must stay generic: no product name, no domain wording, nothing that '
      'reads as if it belongs to one app.',
    );
    expect(
      config.nextStep,
      'run `flutter gen-l10n` and re-run `flutter test test/l10n`',
    );
  });

  test('carina declares no lproj seed, because it has no iOS project', () {
    expect(config.lprojSeed, isNull);
  });
}
