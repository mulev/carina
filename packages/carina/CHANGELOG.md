# Changelog

## 0.1.0

First release of carina as an application framework. Version 0.0.1 was a
placeholder that reserved the name and had no public API, so nothing carries
over from it.

- Licensed under BSD 3-Clause. `NOTICE.md` records where the code came from
  (fablum, an app by the same author) and the relicense that brought it here.
- `runCarina` boots an app: the binding, the orientation lock, the error
  surface, the services the app registers, its startup migrations and the
  startup trace, then the shell behind a splash gate. A registration that
  fails is logged and rolled back on its own. Only one marked `isRequired`
  stops the launch.
- Seventeen facets, each its own library, so an app compiles in only the ones
  it imports: `acquisition`, `catalog`, `collection`, `debug`, `design_system`,
  `guidance`, `help`, `images`, `items`, `l10n`, `layout`, `monetization`,
  `observability`, `opds`, `services`, `utils` and `viewer`.
  `package:carina/carina.dart` is the bootstrap and pulls in only the facets
  the shell mounts.
- Carina's own strings ship in 51 locales.
- No vendor plugins in the core. The six plugins carina depends on bind the
  platform (`path_provider`, `shared_preferences`, `url_launcher`,
  `connectivity_plus`, `device_info_plus`, `permission_handler`), and
  `test/pubspec_plugin_policy_test.dart` fails on any other. Firebase
  reporting is in `carina_firebase`, store purchases in `carina_iap`.
- Apps that already have users keep their stored state. Sort preferences, the
  entitlement flag and the guidance history read the storage keys the app
  already writes, and a startup migration the app ran under its own flag is
  not run a second time.
- Requires Dart `^3.12.0` and Flutter `>=3.44.7`.

Released alongside it: `carina_cli` (the `carina` command), `carina_shots`
(store screenshot capture), `carina_firebase` and `carina_iap`.

## 0.0.1

- Initial placeholder release. Reserves the `carina` package name on pub.dev.
  No public API yet.
