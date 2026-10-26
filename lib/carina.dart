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
/// This root library is the bootstrap facet: `runCarina()`, the `CarinaConfig`
/// override surface, the slot set, the service registry, the startup-migration
/// runner and the binding seam. It pulls in the facets the shell itself mounts
/// — design system, l10n, layout, observability, services, debug — and no
/// others, so an app that never opens an item store or an image cache does not
/// compile one in.
///
/// Carina never depends on flureadium, which is LGPL-3.0. Where a
/// reading capability is needed, carina declares a contract and the application
/// supplies the implementation. `test/package/no_flureadium_import_test.dart`
/// enforces this.
library;

export 'src/bootstrap/carina_app.dart';
export 'src/bootstrap/carina_config.dart';
export 'src/bootstrap/carina_registry.dart';
export 'src/bootstrap/carina_slots.dart';
export 'src/bootstrap/carina_startup_migrations.dart';
export 'src/bootstrap/carina_widgets_binding.dart';
export 'src/bootstrap/debug_log_sink.dart';
export 'src/bootstrap/run_carina.dart';
