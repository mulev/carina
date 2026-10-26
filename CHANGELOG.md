# Changelog

## Unreleased

- Relicensed from proprietary to BSD 3-Clause. `NOTICE.md` records where the
  code came from and who relicensed it.
- Added pub.dev metadata: `repository`, `issue_tracker` and `topics`, plus
  `.pubignore` and `dartdoc_options.yaml` so the published archive and the
  generated API docs carry only the package.
- Added the faceted import paths. Each `package:carina/<facet>.dart` is
  reserved and documents the phase that fills it; none exports anything yet.
- Added the `carina_cli` companion package: `carina.yaml`, `carina new`,
  `carina generate`, `carina sync` and `carina doctor`. It is published
  separately and ships no Flutter dependency; `docs/04-development/cli.md`,
  `docs/04-development/new.md` and `docs/04-development/sync.md` document it.
- Added the `carina_shots` companion package and the `carina shots` command:
  a store-asset capture rig that photographs an app on a device in every
  locale it ships. Carina owns the scene contract, the capture loop, the
  guards and the host handshake; the shot list, the scenes, the fixtures and
  the locale set stay in the app. Apps take `carina_shots` as a
  `dev_dependency`, so nothing of it reaches a release build;
  `docs/04-development/store-assets.md` documents it.
- Added the design system's guidance anchors, so a spotlight can point at a
  control carina builds for itself: `CarinaFab.mainFabKey`,
  `CarinaFabAction.actionKey` and `CarinaAppBar.searchButtonKey` key the
  individual control rather than the subtree around it, and
  `CarinaFab.forceExpanded` shows the action rows with no user tap. All four
  are optional; every existing call site behaves as before.

## 0.0.1

- Initial placeholder release. Reserves the `carina` package name on pub.dev.
  No public API yet.
