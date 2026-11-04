# Toolchain

Carina builds against one Flutter version, and that version is written down
once. The file is `.fvmrc` at the repository root:

```json
{
  "flutter": "3.44.7"
}
```

Flutter 3.44.7 ships Dart 3.12.2. Nothing else in the repo repeats the patch
version, so there is no second copy to drift.

## Getting the pinned SDK

[fvm](https://fvm.app) downloads and links SDKs per project. Install it once,
then run the bootstrap in a fresh clone:

```sh
dart pub global activate fvm   # or: brew tap leoafarias/fvm && brew install fvm
cd carina
fvm install                    # reads .fvmrc, links .fvm/flutter_sdk
```

After that, `fvm flutter` and `fvm dart` are the pinned SDK. Keep a
machine-wide Flutter if you want one; it is not the one this repo builds with.

## Dropping the `fvm` prefix

Typing `fvm` in front of every command gets old, and some tools call bare
`flutter` or `dart` on your behalf. `.envrc` solves that with
[direnv](https://direnv.net):

```sh
PATH_add .fvm/flutter_sdk/bin
```

Run `direnv allow` once after cloning. From then on, every shell that enters
the repo puts the pinned SDK first on `PATH`, and a bare `flutter --version`
reports 3.44.7.

This matters for `./validate`: its rows in `validators.conf` call bare
`flutter` and `dart`. Run it from a direnv-loaded shell, or as
`fvm exec ./validate run phase-exit`. A validator ledger produced against
whatever Flutter happened to be on `PATH` proves nothing about this repo.

## What is tracked

| Path | Tracked | Why |
|---|---|---|
| `.fvmrc` | yes | the version declaration itself |
| `.envrc` | yes | five lines, identical on every machine |
| `.fvm/` | no | a symlink into your own fvm cache |
| `.direnv/` | no | direnv's local cache |
| `.vscode/` | no | this repo has always ignored the whole directory, so fvm's `settings.json` needs no entry of its own |

## The pin and the pubspecs are two different claims

`.fvmrc` says which SDK *this repository* builds with. The `environment:` block
in each pubspec says the floor a *consumer* has to meet:

```yaml
environment:
  sdk: ^3.12.0
  flutter: ">=3.44.7"
```

Six pubspecs carry both lines: the root package, `carina_shots`,
`carina_firebase`, `carina_iap`, `example/`, and the app template under
`carina_cli/.bricks/`. `carina_cli` is pure Dart with no Flutter dependency, so
it declares `sdk` only.

The two claims move together. Raising the pin without raising the floors ships
a package that compiles here and fails for whoever takes it.

## Bumping the version

1. `fvm use <version>` — rewrites `.fvmrc` and relinks `.fvm/flutter_sdk`.
2. Raise `environment.sdk` and `environment.flutter` in the six pubspecs above,
   plus the `sample_app` fixture under `carina_cli/test/fixtures/`.
3. Re-resolve each of the six packages that pub can resolve: the root,
   `carina_cli`, `carina_shots`, `carina_firebase`, `carina_iap` and `example`.
   Relinking the SDK leaves every one of them pointing at the old one.
4. `fvm flutter gen-l10n`, then check that no translated string moved. The
   generator owns `lib/l10n/carina_localizations*.dart`; it never writes `.arb`.
5. `fvm dart format .` from the root. The formatter changes between SDKs more
   often than you would expect, and the `static` validator row fails on a diff.
6. Read https://docs.flutter.dev/release/breaking-changes for every stable
   release between the old version and the new one, and write down a verdict
   for each item — including the ones that do not apply, and why.
7. `./validate run phase-exit` with all six rows green.

Step 6 is the one people skip. The index is short, most items will not apply,
and the ten minutes it costs is the difference between a clean bump and a
mystery failure three weeks later.

## CI reads the same pin

Every `subosito/flutter-action@v2` step in `.github/workflows/` passes
`flutter-version-file: .fvmrc`, so a job installs the version this repo
declares instead of whatever stable happens to be newest that morning. Moving
the pin stays one edit to `.fvmrc`, because nothing under `.github/` names a
version.

Each setup step is followed by `flutter --version`. That line is the only proof
in a job's log that the pin resolved. A version file the action cannot read is
a quiet fallback to the channel rather than an error, so the job goes green
either way.

`Check Formatting` and `Static Analysis` resolve the same five packages before
they run. `dart format` reads a file's language version from its package config
and falls back to the SDK's newest when there is none, so two jobs resolving
different sets would format one file by two different rules. That disagreement
is what the pin exists to end.
