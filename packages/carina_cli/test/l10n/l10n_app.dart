import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The `l10n.yaml` every fixture in this phase carries: `app_`-prefixed ARBs
/// under `lib/l10n`.
const _appL10nYaml = r'''
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
''';

/// The English template: two strings, one of them with a placeholder, both
/// described, plus an `@@locale` that must reach neither payload block.
const _enArb = r'''
{
  "@@locale": "en",
  "commonLoading": "Loading...",
  "@commonLoading": {
    "description": "Shown while a page is loading"
  },
  "greeting": "Hello, {name}",
  "@greeting": {
    "description": "Home screen greeting",
    "placeholders": {
      "name": {
        "type": "String"
      }
    }
  }
}
''';

/// The German translation, carrying a description of its own so a render can
/// prove the locale's metadata is discarded.
const deArb = r'''
{
  "@@locale": "de",
  "commonLoading": "Loading...",
  "@commonLoading": {
    "description": "NEVER RENDERED - the locale's own metadata is discarded"
  },
  "greeting": "Hallo, {name}"
}
''';

/// The French translation.
const _frArb = r'''
{
  "@@locale": "fr",
  "commonLoading": "Chargement...",
  "greeting": "Bonjour, {name}"
}
''';

/// An app's review config, with komiro's real values.
const appReviewConfig = r'''
review:
  product: Komiro's UI strings
  register: reader app
  keep_untranslated: [Komiro, EPUB, PDF, TTS, OPDS, FB2, DJVU, URL, PIN, Project Gutenberg, Files (the iOS app name)]
  example: |
    <input_excerpt>
    EN homeWelcomeTitle: "Welcome to Komiro"
    DE homeWelcomeTitle: "Willkommen bei Komiro"
    EN deleteBookConfirm: "Are you sure you want to delete \"{title}\"?"
    DE deleteBookConfirm: "Möchten Sie {title} wirklich löschen?"
    </input_excerpt>
    <output_excerpt>
    "issues": {
      "deleteBookConfirm": {
        "issues": ["Drops surrounding quotes around {title}. EN frames the title as a quoted string; DE should match for consistency with the rest of the app's delete confirmations."],
        "suggested": "Möchten Sie \"{title}\" wirklich löschen?"
      }
    }
    </output_excerpt>
  next_step: regenerate AppLocalizations (VS Code does this on save) and re-run flutter test
''';

/// Carina's own review config, the values phase 7 writes into this repo.
const carinaReviewConfig = r'''
review:
  product: Carina's framework UI strings
  register: consumer app
  keep_untranslated: [Carina, URL, PIN]
  genericity_rule: >-
    These are framework strings shared by every app built on Carina. They
    must stay generic: no product name, no domain wording, nothing that
    reads as if it belongs to one app.
  example: |
    <input_excerpt>
    EN commonLoading: "Loading..."
    DE commonLoading: "Loading..."
    EN commonDownloadFailedRetry: "Download failed. Double tap to retry."
    DE commonDownloadFailedRetry: "Download fehlgeschlagen. Doppeltippen."
    </input_excerpt>
    <output_excerpt>
    "issues": {
      "commonLoading": {
        "issues": ["Left in English. German UI says \"Wird geladen…\" for an in-progress load."],
        "suggested": "Wird geladen…"
      },
      "commonDownloadFailedRetry": {
        "issues": ["Drops the purpose of the double tap. This is a screen-reader label, so the action it announces has to be explicit."],
        "suggested": "Download fehlgeschlagen. Zum Wiederholen doppeltippen."
      }
    }
    </output_excerpt>
  next_step: run `flutter gen-l10n` and re-run `flutter test test/l10n`
''';

/// Writes a minimal app with an ARB set and a locale config into a temp dir.
///
/// [carinaL10nYaml] replaces the app-style review config, which is how a case
/// renders the framework's own prompt instead of an app's.
TargetApp writeL10nApp({String? carinaL10nYaml}) {
  final dir = Directory.systemTemp.createTempSync('carina_cli_l10n_');
  addTearDown(() => dir.deleteSync(recursive: true));
  writeAppFile(p.join(dir.path, 'l10n.yaml'), _appL10nYaml);
  writeAppFile(
    p.join(dir.path, 'carina_l10n.yaml'),
    carinaL10nYaml ?? appReviewConfig,
  );
  writeAppFile(p.join(dir.path, 'lib', 'l10n', 'app_en.arb'), _enArb);
  writeAppFile(p.join(dir.path, 'lib', 'l10n', 'app_de.arb'), deArb);
  writeAppFile(p.join(dir.path, 'lib', 'l10n', 'app_fr.arb'), _frArb);
  return TargetApp.at(dir.path);
}

/// Writes [contents] to [path], creating the directories above it.
void writeAppFile(String path, String contents) => (File(
  path,
)..parent.createSync(recursive: true)).writeAsStringSync(contents);
