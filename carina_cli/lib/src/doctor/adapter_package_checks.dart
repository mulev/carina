import 'app_files.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Carina's adapter packages, and what each one gives the app that adds it.
const _adapterPackages = <String, String>{
  'carina_firebase': 'the Firebase-backed observability adapters',
  'carina_iap': 'the in_app_purchase-backed PurchaseStore',
};

/// Reports an adapter package the app's code imports without declaring.
///
/// Carina's core links no vendor plugin, so Firebase and the store adapter
/// ship as packages an app adds by name. Code that imports one resolves for
/// as long as something else in the app's graph happens to carry it, and
/// stops compiling the day that changes — the failure mode the split
/// introduces, and the one `carina doctor` exists to catch early.
List<DoctorFinding> checkAdapterPackages(TargetApp app) {
  final declared = declaredDependencies(pubspecOf(app));
  return [
    for (final MapEntry(key: package, value: provides)
        in _adapterPackages.entries)
      if (!declared.contains(package) && libMentions(app, 'package:$package/'))
        DoctorFinding.error(
          'The app imports $package without declaring it',
          detail:
              'lib/ imports package:$package/\n'
              'pubspec.yaml declares no $package, so $provides reach this '
              "app only through another package's graph",
          fix: 'flutter pub add $package',
        ),
  ];
}
