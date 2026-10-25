/// Carina — an opinionated, domain-agnostic Flutter application framework.
///
/// Carina is imported one facet at a time. Each facet is a separate library, so
/// an app that never calls `package:carina/monetization.dart` does not compile
/// it in:
///
/// ```dart
/// import 'package:carina/design_system.dart';
/// import 'package:carina/collection.dart';
/// ```
///
/// This root library carries the bootstrap entry point `runCarina()` and the
/// `CarinaConfig` override surface, which Phase 13 lands. Until then it is a
/// documentation anchor and exports nothing.
///
/// Carina never depends on flureadium, which is LGPL-3.0. Where a
/// reading capability is needed, carina declares a contract and the application
/// supplies the implementation. `test/package/no_flureadium_import_test.dart`
/// enforces this.
library;
