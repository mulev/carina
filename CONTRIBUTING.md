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
fvm install                    # reads .fvmrc: Flutter 3.44.7 / Dart 3.12.2
direnv allow                   # optional: drops the `fvm` prefix
fvm flutter pub get
fvm flutter test
```

Carina pins its Flutter version in `.fvmrc`, and every command has to go
through that pin. [`docs/04-development/toolchain.md`](docs/04-development/toolchain.md)
explains how the pin, the `environment:` floors and `./validate` fit together.

The repo holds six pubspecs pub can resolve: the root package, `carina_cli`,
`carina_shots`, `carina_firebase`, `carina_iap` and `example/`. The last
command above resolves the root and the example; the four siblings each need
their own `pub get` when their dependencies move.

## Project Structure

```
carina/
├── lib/
│   ├── carina.dart          # root library: bootstrap and the override surface
│   ├── <facet>.dart         # one public import path per facet
│   └── src/<facet>/         # implementation, never imported directly
├── test/
│   ├── package/             # package-level invariants
│   └── <facet>/             # mirrors lib/src/<facet>/
└── docs/                    # numbered documentation sections
```

[`docs/02-architecture/package-layout.md`](docs/02-architecture/package-layout.md)
is the full reference: which facet is which, and which one owns the code you
are about to write.

## Where code goes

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
3. Run `flutter analyze --fatal-infos --fatal-warnings` and `flutter test`.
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
so should you before opening a PR.

```bash
flutter test                                              # the package
flutter test test/package/no_flureadium_import_test.dart  # one file
flutter test --coverage                                   # with lcov output
(cd carina_cli && dart test)                              # the command line
(cd carina_shots && flutter test)                         # the screenshot tool
(cd carina_firebase && flutter test)                      # the Firebase adapters
(cd carina_iap && flutter test)                           # the store adapter
```

Every change to behaviour comes with a test that fails without it.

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
