import 'package:args/args.dart';

import 'app_variables.dart';

/// Declares `carina new`'s option surface on [parser].
///
/// Here rather than in the command, so [AppVariables.fromArgs] and the
/// rejections it raises are testable without building a command runner.
void declareAppOptions(ArgParser parser) {
  parser
    ..addOption('org', defaultsTo: 'com.example', help: 'Reverse-DNS prefix.')
    ..addOption(
      'platforms',
      defaultsTo: 'ios,android',
      help:
          'Comma-separated: '
          '${AppPlatform.values.map((platform) => platform.name).join(', ')}.',
    )
    ..addOption(
      'display-name',
      help: 'What a user sees. Defaults to a title-cased app name.',
    )
    ..addOption(
      'description',
      defaultsTo: 'A carina app.',
      help: "The app's one-line description.",
    )
    ..addOption(
      'support-email',
      defaultsTo: 'support@example.com',
      help: 'Where a user writes when something breaks.',
    )
    ..addOption('repository', help: 'Source repository URL.')
    ..addOption(
      'item',
      defaultsTo: 'item',
      help: "The app's item noun — carina ships none.",
    )
    ..addOption(
      'item-plural',
      help: "The item noun's plural. Defaults to the noun plus an s.",
    )
    ..addOption(
      'licence',
      defaultsTo: 'BSD-3-Clause',
      help: 'SPDX id: ${shippedLicences.join(', ')}.',
    )
    ..addOption(
      'carina-path',
      help: 'Depend on a carina checkout at this path instead of pub.dev.',
    )
    ..addOption(
      'guidance-renderer',
      defaultsTo: 'inline-note',
      allowed: ['inline-note', 'spotlight'],
      help: 'How a guidance lesson is drawn.',
    )
    ..addFlag(
      'monetization',
      negatable: false,
      help: "Carina's purchase plumbing and paywall.",
    )
    ..addFlag(
      'guidance',
      negatable: false,
      help: "Carina's teaching engine and a lesson catalog.",
    )
    ..addFlag(
      'catalog',
      negatable: false,
      help: 'A remote-catalog screen over the OPDS dialect.',
    )
    ..addFlag(
      'viewer',
      negatable: false,
      help: 'The chrome around one open item.',
    )
    ..addFlag(
      'store',
      negatable: false,
      help: "Persist the collection in carina's item store.",
    )
    ..addFlag(
      'debug-overlay',
      negatable: false,
      help: "Carina's debug overlay, in debug builds.",
    )
    ..addFlag('all', negatable: false, help: 'Every subsystem above.')
    ..addFlag(
      'integration-tests',
      negatable: false,
      help: 'The integration-test rig and its fixture flavor.',
    );
}
