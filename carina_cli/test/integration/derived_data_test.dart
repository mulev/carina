@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/derived_data.dart';

/// The workspace tree the cases query for. It never has to exist: a recorded
/// `WorkspacePath` outliving its tree is the whole defect this helper finds.
const String _root = '/tmp/carina_new_full123';

/// A throwaway stand-in for `~/Library/Developer/Xcode/DerivedData`.
Directory _derivedData() {
  final root = Directory.systemTemp.createTempSync('derived_data_');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  return root;
}

/// Writes one DerivedData entry named [name] under [root].
///
/// The plist is XML rather than the binary Xcode writes, which `plutil` reads
/// the same way. Omitting [workspacePath] writes a plist with no
/// `WorkspacePath` key; `infoPlist: false` writes no plist at all. Those are
/// the two shapes an interrupted build leaves behind.
void _entry(
  Directory root,
  String name, {
  String? workspacePath,
  bool infoPlist = true,
}) {
  final entry = Directory(p.join(root.path, name))..createSync(recursive: true);
  if (!infoPlist) return;
  final key = workspacePath == null
      ? ''
      : '\t<key>WorkspacePath</key>\n\t<string>$workspacePath</string>\n';
  File(p.join(entry.path, 'info.plist')).writeAsStringSync(
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<plist version="1.0">\n'
    '<dict>\n$key</dict>\n'
    '</plist>\n',
  );
}

/// Writes the build system's own workspace record into [name]'s entry.
///
/// The container Xcode opens for a project's implicit workspace never gets an
/// `info.plist`; this JSON file is the only place its path is recorded.
void _pifWorkspace(Directory root, String name, String workspacePath) {
  File(
      p.join(
        root.path,
        name,
        'Build',
        'Intermediates.noindex',
        'XCBuildData',
        'PIFCache',
        'workspace',
        'WORKSPACE@v11_hash=51e96e96d427863d62c86d35f50bd667-json',
      ),
    )
    ..createSync(recursive: true)
    ..writeAsStringSync(
      jsonEncode({'guid': 'Workspace:$workspacePath', 'path': workspacePath}),
    );
}

Iterable<String> _names(List<Directory> entries) =>
    entries.map((entry) => p.basename(entry.path));

void main() {
  test('an entry whose workspace is inside the root is returned', () {
    final derivedData = _derivedData();
    _entry(
      derivedData,
      'Runner-inside',
      workspacePath: '$_root/demo_full/ios/Runner.xcworkspace',
    );

    expect(_names(derivedDataFor(_root, derivedData: derivedData)), [
      'Runner-inside',
    ]);
  });

  test('an entry belonging to another project is left alone', () {
    final derivedData = _derivedData();
    _entry(
      derivedData,
      'Runner-other',
      workspacePath: '/Users/someone/other_app/ios/Runner.xcworkspace',
    );

    expect(derivedDataFor(_root, derivedData: derivedData), isEmpty);
  });

  test('an entry with no info.plist is skipped', () {
    final derivedData = _derivedData();
    _entry(derivedData, 'Runner-partial', infoPlist: false);

    expect(derivedDataFor(_root, derivedData: derivedData), isEmpty);
  });

  test('an entry whose info.plist has no WorkspacePath is skipped', () {
    final derivedData = _derivedData();
    _entry(derivedData, 'Runner-keyless');

    expect(derivedDataFor(_root, derivedData: derivedData), isEmpty);
  });

  test('a sibling tree sharing the root as a text prefix is not a match', () {
    final derivedData = _derivedData();
    _entry(
      derivedData,
      'Runner-sibling',
      workspacePath: '$_root-sibling/demo_full/ios/Runner.xcworkspace',
    );

    expect(derivedDataFor(_root, derivedData: derivedData), isEmpty);
  });

  test('a DerivedData root that does not exist yields nothing', () {
    final derivedData = _derivedData();
    final missing = Directory(p.join(derivedData.path, 'never_ran'));

    expect(derivedDataFor(_root, derivedData: missing), isEmpty);
  });

  test('a loose file in the DerivedData root is ignored', () {
    final derivedData = _derivedData();
    File(p.join(derivedData.path, '.DS_Store')).writeAsStringSync('');
    _entry(
      derivedData,
      'Runner-inside',
      workspacePath: '$_root/demo_full/ios/Runner.xcworkspace',
    );

    expect(_names(derivedDataFor(_root, derivedData: derivedData)), [
      'Runner-inside',
    ]);
  });

  test('an entry with only a build-system workspace record is returned', () {
    final derivedData = _derivedData();
    _entry(derivedData, 'Runner-implicit', infoPlist: false);
    _pifWorkspace(
      derivedData,
      'Runner-implicit',
      '$_root/demo_full/ios/Runner.xcodeproj/project.xcworkspace',
    );

    expect(_names(derivedDataFor(_root, derivedData: derivedData)), [
      'Runner-implicit',
    ]);
  });

  test('a build-system record for another project is left alone', () {
    final derivedData = _derivedData();
    _entry(derivedData, 'Runner-implicit-other', infoPlist: false);
    _pifWorkspace(
      derivedData,
      'Runner-implicit-other',
      '/Users/someone/other_app/ios/Runner.xcodeproj/project.xcworkspace',
    );

    expect(derivedDataFor(_root, derivedData: derivedData), isEmpty);
  });
}
