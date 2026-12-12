import 'package:carina_cli/src/new/carina_app_bundle.dart';
import 'package:mason/mason.dart';
import 'package:test/test.dart';

import '../helpers/render_brick.dart';

/// The bundle is generated, so it can only be trusted if something fails when
/// a template is edited and `dart run tool/bundle_brick.dart` is not.
void main() {
  test('the checked-in bundle matches the brick on disk', () {
    final fresh = createBundle(brickDirectory);

    expect(
      _fingerprint(carinaAppBundle),
      _fingerprint(fresh),
      reason:
          'the brick moved without its bundle — run '
          '`dart run tool/bundle_brick.dart` and commit the result',
    );
  });
}

/// Path-to-content for every bundled file, ordered, plus the brick's own
/// metadata — everything a generation reads, and nothing that depends on the
/// order a directory happened to list in.
Map<String, Object?> _fingerprint(MasonBundle bundle) => {
  'name': bundle.name,
  'description': bundle.description,
  'version': bundle.version,
  'vars': {
    for (final entry in bundle.vars.entries) entry.key: entry.value.toJson(),
  },
  'files': {
    for (final file
        in bundle.files.toList()..sort((a, b) => a.path.compareTo(b.path)))
      file.path: file.data,
  },
};
