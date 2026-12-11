import 'app_files.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports a package the app's code imports without declaring.
///
/// Carina links no vendor plugin and no facet of it requires a package, so
/// every package an app's own code reaches for is one the app chose —
/// `carina_firebase` behind the observability interfaces, `carina_iap`
/// behind the billing seam, `sqflite` behind the item store. Code that
/// imports one it never declared resolves for as long as something else in
/// its graph happens to carry that package, and stops compiling the day that
/// changes: a transitive dependency is not a contract.
///
/// All three dependency blocks count as declaring, because a harness that
/// takes a package as a `dev_dependency` and a checkout that pins one through
/// `dependency_overrides` both have it.
List<DoctorFinding> checkDeclaredImports(TargetApp app) {
  final pubspec = pubspecOf(app);
  final declared = declaredPackages(pubspec);
  final own = declaredName(pubspec);
  final undeclared =
      libImportedPackages(app)
          .where((package) => package != own && !declared.contains(package))
          .toList()
        ..sort();
  return [
    for (final package in undeclared)
      DoctorFinding.error(
        'The app imports $package without declaring it',
        detail:
            'lib/ imports package:$package/\n'
            'pubspec.yaml declares no $package, so it reaches this app only '
            "through another package's graph",
        fix: 'flutter pub add $package',
      ),
  ];
}
