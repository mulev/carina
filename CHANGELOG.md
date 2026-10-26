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

## 0.0.1

- Initial placeholder release. Reserves the `carina` package name on pub.dev.
  No public API yet.
