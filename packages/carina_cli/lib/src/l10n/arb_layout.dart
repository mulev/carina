import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';

/// Where an app's ARB files live, as its `l10n.yaml` declares it.
class ArbLayout {
  /// Declares a layout rooted at [arbDir], whose files are named
  /// `<prefix><locale>.arb`.
  const ArbLayout({
    required this.arbDir,
    required this.prefix,
    this.templateLocale = 'en',
  });

  /// Reads [app]'s `l10n.yaml`.
  factory ArbLayout.of(TargetApp app) {
    final file = File(app.l10nYaml);
    if (!file.existsSync()) {
      throw CarinaSchemaError(
        'l10n.yaml',
        'does not exist; the app must declare arb-dir and template-arb-file',
        path: app.l10nYaml,
      );
    }
    return ArbLayout.parse(
      file.readAsStringSync(),
      path: app.l10nYaml,
      root: app.root,
    );
  }

  /// Parses the `l10n.yaml` [source] read from [path], resolving `arb-dir`
  /// against [root].
  factory ArbLayout.parse(
    String source, {
    required String path,
    required String root,
  }) {
    final doc = loadYaml(source);
    if (doc is! YamlMap) {
      throw CarinaSchemaError('l10n.yaml', 'is not a YAML map', path: path);
    }
    final arbDir = doc['arb-dir'];
    if (arbDir is! String || arbDir.isEmpty) {
      throw CarinaSchemaError('arb-dir', 'must be a directory', path: path);
    }
    final template = doc['template-arb-file'];
    if (template is! String || template.isEmpty) {
      throw CarinaSchemaError(
        'template-arb-file',
        'must name the English template ARB',
        path: path,
      );
    }
    final base = p.basename(template);
    if (!base.endsWith('en.arb') || base == 'en.arb') {
      throw CarinaSchemaError(
        'template-arb-file',
        'must end in en.arb after a prefix, as in app_en.arb; got "$base"',
        path: path,
      );
    }
    return ArbLayout(
      arbDir: p.join(root, arbDir),
      prefix: base.substring(0, base.length - 'en.arb'.length),
    );
  }

  /// The directory holding every ARB, resolved against the app root.
  final String arbDir;

  /// What every ARB filename starts with — `carina_` or `app_`.
  final String prefix;

  /// The locale the template file carries. Every script this replaces
  /// assumed `en`, so nothing reads this as anything else yet.
  final String templateLocale;

  /// The English template.
  String get templatePath => arbFor(templateLocale);

  /// The ARB file [locale] is stored in, whether or not it exists.
  ///
  /// Every phase that names a locale's ARB goes through here rather than
  /// repeating the join.
  String arbFor(String locale) => p.join(arbDir, '$prefix$locale.arb');

  /// Every ARB file under [arbDir], the template included.
  ///
  /// Sorted on the full path, byte for byte, which is what
  /// `sorted(L10N_DIR.glob("carina_*.arb"))` did in the Python it replaces:
  /// `.` (0x2E) sorts before `_` (0x5F), so `pt` comes before `pt_BR` and
  /// `zh` before `zh_TW`.
  ///
  /// The unfiltered list is the public one because `carina l10n update
  /// --delete` operates on every ARB, template included. [locales] is derived
  /// from it, so the glob and the sort exist once.
  List<String> arbFiles() {
    final dir = Directory(arbDir);
    if (!dir.existsSync()) return const [];
    return <String>[
      for (final entity in dir.listSync())
        if (entity is File &&
            p.extension(entity.path) == '.arb' &&
            p.basename(entity.path).startsWith(prefix))
          entity.path,
    ]..sort();
  }

  /// Every locale with an ARB on disk, template excluded.
  List<String> locales() => [
    for (final path in arbFiles())
      p.basenameWithoutExtension(path).substring(prefix.length),
  ]..removeWhere((locale) => locale == templateLocale);
}

/// One ARB file's contents, in the order the file holds them.
///
/// `jsonDecode` hands back a `LinkedHashMap`, so iterating [entries] walks the
/// file's own key order — `@@locale` first, every `@key` description block
/// still adjacent to the key it documents. Nothing here adds, removes or
/// reorders a key; a writer mutates values in place and re-renders the whole
/// map, which is exactly what the Python did.
class ArbDocument {
  /// Holds [entries], to be rendered with or without a final newline.
  ArbDocument(this.entries, {required this.trailingNewline});

  /// Decodes [source].
  factory ArbDocument.parse(String source) => ArbDocument(
    jsonDecode(source) as Map<String, dynamic>,
    trailingNewline: source.endsWith('\n'),
  );

  /// Reads the ARB at [path].
  static ArbDocument read(String path) =>
      ArbDocument.parse(File(path).readAsStringSync());

  /// The decoded file, in file order.
  final Map<String, dynamic> entries;

  /// Whether the file on disk ended in a newline.
  final bool trailingNewline;

  /// The bytes to write back.
  ///
  /// `JsonEncoder.withIndent('  ')` matches Python's
  /// `json.dumps(..., ensure_ascii=False, indent=2)`: two-space indent, and
  /// non-ASCII emitted raw rather than as `\uXXXX`.
  String render() {
    const encoder = JsonEncoder.withIndent('  ');
    final body = encoder.convert(entries);
    return trailingNewline ? '$body\n' : body;
  }
}
