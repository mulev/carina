# Contributing to Carina

Thanks for your interest in contributing. Carina is pre-1.0 and being extracted
from a shipping application one facet at a time, so the most useful
contributions right now are bug reports with a reproduction, and changes that
make an existing facet correct rather than wider.

Everyone taking part is held to the [Code of Conduct](CODE_OF_CONDUCT.md).

## Development Setup

```bash
git clone https://github.com/mulev/carina.git
cd carina
dart pub global activate fvm   # once per machine
fvm install                    # installs the SDK .fvmrc pins
direnv allow                   # optional: drops the `fvm` prefix
fvm flutter pub get                       # resolves the workspace
(cd packages/carina_cli && dart pub get)  # resolves the CLI
cd packages/carina && fvm flutter test
```

Carina pins its Flutter version in `.fvmrc`, and every command has to go
through that pin. [`docs/04-development/toolchain.md`](docs/04-development/toolchain.md)
explains how the pin, the `environment:` floors and `./validate` fit together.

Every package lives under `packages/`. The root `pubspec.yaml` is a pub
workspace with four members: `carina`, `carina_shots`, `carina_firebase` and
`carina_iap`, so one `flutter pub get` at the root resolves them together, and
carina's example with them. `carina_cli` and `packages/carina/example` sit
outside the workspace and resolve on their own: the CLI needs a newer
`test_api` than Flutter's `flutter_test` pins, and the example ships in
carina's archive, where `resolution: workspace` cannot resolve.

## Project Structure

```
carina/
├── pubspec.yaml                 # the pub workspace
├── packages/
│   ├── carina/
│   │   ├── lib/
│   │   │   ├── carina.dart      # root library: bootstrap and the override surface
│   │   │   ├── <facet>.dart     # one public import path per facet
│   │   │   └── src/<facet>/     # implementation, never imported directly
│   │   ├── test/
│   │   │   ├── package/         # package-level invariants
│   │   │   └── <facet>/         # mirrors lib/src/<facet>/
│   │   └── example/             # the reference app
│   ├── carina_cli               # the `carina` command
│   ├── carina_shots             # store-asset capture
│   ├── carina_firebase          # the Firebase adapters
│   └── carina_iap               # the store adapter
└── docs/                        # numbered documentation sections
```

[`docs/02-architecture/package-layout.md`](docs/02-architecture/package-layout.md)
is the full reference: which facet is which, and which one owns the code you
are about to write.

## Where code goes

Paths in this section and the next are in `packages/carina/`.

- Implementation lives under `lib/src/<facet>/`, one concern per file.
- A symbol is public only when its facet barrel, `lib/<facet>.dart`, exports
  it. Nothing under `lib/src/` is imported directly by a consuming app, and
  `dartdoc_options.yaml` keeps it out of the published API docs.
- Tests mirror the source tree: code in `lib/src/items/item_store.dart` is
  tested by `test/items/item_store_test.dart`. Package-wide rules live in
  `test/package/`.
- 300 LOC per file is the limit. Over it, either split — each new file needs
  its own name, its own reason to exist and its own test — or say in the pull
  request why the cohesive form is better than every split you considered.
- No horizontal-layer folders. `lib/src/services/` holds named cross-cutting
  contracts, each in its own file under its own domain name; it is not a
  catch-all, and neither is the `utils` facet.

## The flureadium rule

A change that makes `lib/` depend on `package:flureadium` will be rejected, and
`test/package/no_flureadium_import_test.dart` rejects it before a human reads
the diff. flureadium is LGPL-3.0 and Dart links statically, so an LGPL node
anywhere in carina's dependency graph propagates copyleft to every application
that depends on carina.

Where a reading capability is needed, declare a contract in carina and let the
application supply the implementation. The rule is about the licence, not about
flureadium: no copyleft dependency is added to this package, and every new
dependency is recorded with its licence in the pull request.

## Code Style

- `dart format .` before committing — CI fails on a diff.
- `flutter analyze --fatal-infos --fatal-warnings` must be clean.
  `analysis_options.yaml` is strict on purpose: strict casts, strict inference,
  strict raw types, and dartdoc comments required on every public member.
- Follow the patterns already in the facet you are touching rather than
  introducing a second convention beside them.

## Making Changes

1. Create a branch from `main`.
2. Write the test first, watch it fail, then make it pass.
3. Run `flutter analyze --fatal-infos --fatal-warnings` from the repo root,
   and `flutter test` from `packages/carina`.
4. Run `dart format .`.
5. Update the docs page for the subsystem you changed, under `docs/`.

## Pull Request Process

1. Fill in the pull request template — summary, linked issue, the checks you
   ran, the docs you touched.
2. A ported test must pass unchanged except for its import path and the
   renamed domain vocabulary. If it needed real changes, say which and why.
3. Keep the pull request to one logical change. Several unrelated fixes are
   several pull requests.
4. CI must be green before review.

## Reporting Issues

Open an issue with the bug report form and include:

- `flutter --version` output
- The platform you saw it on
- A minimal reproduction
- Expected versus actual behaviour
- Any error message and stack trace in full

Vulnerabilities do not go in the issue tracker — see
[`SECURITY.md`](SECURITY.md).

## Testing

The repo holds five packages, and each runs its own suite. CI runs all five;
so should you before opening a PR. From the repo root:

```bash
(cd packages/carina && flutter test)                      # the package
(cd packages/carina && flutter test test/package/no_flureadium_import_test.dart)  # one file
(cd packages/carina && flutter test --coverage)           # with lcov output
(cd packages/carina_cli && dart test)                     # the command line
(cd packages/carina_shots && flutter test)                # the screenshot tool
(cd packages/carina_firebase && flutter test)             # the Firebase adapters
(cd packages/carina_iap && flutter test)                  # the store adapter
```

Every change to behaviour comes with a test that fails without it.

### A test that spawns an SDK tool names it by absolute path

`Process.run` resolves a bare `dart` or `flutter` through the child's `PATH`,
and `~/.fvm-shim` resolves that by walking up from the *child's* working
directory. A case that runs in a temp tree is outside every fvm project, so a
bare name there is the machine's global SDK, which cannot read this repo's
`sdk: ^3.12.0` — the suite then fails on a language-version error that has
nothing to do with the change.

In `packages/carina_cli`, resolve it with `toolPath('dart', carinaRoot)`
(`lib/src/proc/tool_paths.dart`, `test/helpers/sample_app.dart`). In carina,
use the file's own `_dart` final — carina is published, so it does not take a
dev-dependency on the CLI to share a constant.
`packages/carina/test/package/pinned_sdk_spawn_test.dart` rejects a regression before a human
reads the diff, the way the flureadium guard above does.

### A test that triggers an Xcode build reclaims its derived data

Xcode writes `~/Library/Developer/Xcode/DerivedData/<Workspace>-<hash>/` and
keeps it after the tree it was built for is gone; the hash is never reused, so
a suite that generates an app per run leaks one tree per run. That reached
94 GB during the universal-runner epic, filled the volume and failed the
`cli` validator row inside a generated app's own build.

`packages/carina_cli/test/integration/carina_new_validates_test.dart` sweeps the
entries whose recorded workspace path lies inside its own workspace
(`test/helpers/derived_data.dart`), then asserts nothing of its own is left.
One app leaves two containers: `flutter build ios` opens
`ios/Runner.xcworkspace`, whose container records its path in `info.plist`
and holds the build products, and the project's implicit
`ios/Runner.xcodeproj/project.xcworkspace`, whose container never gets an
`info.plist` and names its path only in the build system's own cache. The
helper reads both, because reading only the first leaves a dead container per
generated app behind.

`flutter build ios` takes no `-derivedDataPath` and `FLUTTER_XCODE_*` only
injects build settings, so reclaiming it afterwards is the only lever —
keep the sweep whenever you add a case that builds a native target.

## Documentation

When you add a public API:

1. Write dartdoc comments on every public member — the analyzer enforces this.
2. Include a usage example in the doc comment of the entry point.
3. Update the page for that subsystem under `docs/`, and the index at
   [`docs/README.md`](docs/README.md) if you added a page.

## Questions

Open a discussion rather than an issue. Questions about whether something
belongs in carina at all are welcome — the answer is usually "does a second
application need it?".
