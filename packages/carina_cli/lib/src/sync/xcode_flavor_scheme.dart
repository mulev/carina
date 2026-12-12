/// One flavor's shared scheme, derived from the project's own
/// `Runner.xcscheme` in [source].
///
/// A flutter flavor on iOS is a scheme of that name whose actions point at
/// the `<mode>-<flavor>` build configurations. Everything else about the
/// scheme — the blueprint identifiers, the testables, the Flutter pre-action
/// — belongs to this project, so the scheme is its own with five attributes
/// rewritten rather than a template carina ships and keeps current.
String flavorScheme(String source, {required String flavor}) =>
    source.replaceAllMapped(
      _buildConfiguration,
      (match) => 'buildConfiguration = "${match.group(1)}-$flavor"',
    );

final _buildConfiguration = RegExp(
  r'buildConfiguration = "(Debug|Release|Profile)"',
);
