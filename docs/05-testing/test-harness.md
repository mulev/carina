# Test harness

Nine files under [`test/helpers/`](../../packages/carina/test/helpers), the rule carina follows
instead of a shared mocks file, and the list of helpers a later phase still
owes. Read this before you write a test here.

## The helpers

Each helper is one file with one job. Most carry their own test file beside
them; the ones that only mount a widget, read a tree or supply a fixture are
proved by the suites that use them. There is no `helpers.dart` barrel and
there will not be one — a suite imports the one file it needs, by relative
path.

| File | Public API | What it gives you |
|---|---|---|
| [`pump_until.dart`](../../packages/carina/test/helpers/pump_until.dart) | `pumpUntil`, `pumpUntilFound`, `pumpUntilGone` | A bounded wait for screens `pumpAndSettle` would hang on. |
| [`semantics_traversal.dart`](../../packages/carina/test/helpers/semantics_traversal.dart) | `semanticsLabelsInTraversalOrder` | The labels a screen reader reads, in the order it reads them. |
| [`pinned_window.dart`](../../packages/carina/test/helpers/pinned_window.dart) | `pinWindow` | A stated window size for the rest of the test, restored afterwards. |
| [`fake_path_provider.dart`](../../packages/carina/test/helpers/fake_path_provider.dart) | `installFakePathProvider` | A documents directory that answers instead of hanging. |
| [`mock_convention.dart`](../../packages/carina/test/helpers/mock_convention.dart) | `TestTreeFile`, `readTestTree`, `mockConventionViolations` | The structural check behind the rule below. |
| [`carina_test_app.dart`](../../packages/carina/test/helpers/carina_test_app.dart) | `pumpCarinaApp` | A carina-themed `MaterialApp` around your widget, and a key to a context below the theme. |
| [`harness_isolation_test.dart`](../../packages/carina/test/helpers/harness_isolation_test.dart) | — | Proves the helpers compose and that none of them leaks into the next test. |
| [`test_item.dart`](../../packages/carina/test/helpers/test_item.dart) | `TestItem`, `testItem`, `testItemKind` | A `CarinaItem` with no domain of its own, every field defaulted. |
| [`donor_item_kinds.dart`](../../packages/carina/test/helpers/donor_item_kinds.dart) | `fablumKinds`, `komiroKinds`, `gardenKinds` and the kinds behind them | The two donor apps' real kind lists, and a non-file app's, in one place. |
| [`stored_item.dart`](../../packages/carina/test/helpers/stored_item.dart) | `StoredItem`, `storedItem`, `StoredItemCodec`, `storedItemSchema`, `encodeCover`, `decodeCover` | A `TestItem` with two app columns, the codec that persists it, and the schema that declares them — what every store suite stores. |
| [`filter_flavours.dart`](../../packages/carina/test/helpers/filter_flavours.dart) | `Flavour`, `flavourLabel` | An app-declared filter dimension's 22 values and a locale-aware label for them, standing in for fablum's `BookGenre`. |

Three things worth knowing before you reach for one:

`pumpUntil` accumulates time from its own pump step, not from the wall clock.
Rewrite it against `DateTime.now()` and it will still pass its own test while
hanging every widget suite that uses the fake clock.

`pinWindow` takes the size — there is no phone default and no named constants.
The harness's own default view is 800x600 logical points, and a layout case
that does not name its window is asserting against that accident. Phase 10
owns the named breakpoint sizes, next to the breakpoints they exercise.

Both `pinWindow` and `installFakePathProvider` register their own tear-down, so
they are safe to call from `setUp` as well as from a test body.
`harness_isolation_test.dart` holds a case for each style.

## Mock generation

**Carina has no `test/mocks/` directory and no global `@GenerateMocks` list.**

fablum has one: 21 mocked types in a single compilation unit. Every test that
needs one mock compiles the whole graph. Three reasons that cannot come here:

1. It would re-link the facets carina exists to keep separable. A shared mocks
   file imports `monetization`, `catalog`, `viewer` and `items` together, so
   the first test touching any of them compiles all of them, and one facet that
   fails to build takes every unrelated suite down with it.
2. It would need `flureadium`, which carina never imports — not in `lib/`, and
   not in the test tree either, where it would still show up in the package's
   dev dependency graph.
3. It churns. fablum's generated file is 3192 lines, regenerated whole whenever
   any mocked type changes. Every phase would be editing the same 3000-line
   diff nobody can review.

### The rules

**1. Default to a hand-written fake, next to the suite that uses it.** Carina's
injected seams are small contracts it defines itself, and a dozen lines
implementing one beats a generated mock that needs a build step. fablum reached
the same conclusion from the other direction: a generated mock throws
`MissingStubError` on any unstubbed non-nullable return, which turns a harmless
no-op into a failure in a test that is not about that collaborator. A fake used
by one suite lives beside it as `test/<facet>/<name>_fake.dart`. One used by
two or more suites in the same facet moves to `test/helpers/`.

**2. Reach for mockito only to verify an interaction on a type carina does not
own** — call counts, argument capture, a platform type like `http.Client`.
Nothing else justifies codegen.

**3. When you do, the spec lives in the test file that needs it.** Put the
annotation directly above that file's `main()`. `build_runner` writes
`<that_file>.mocks.dart` beside it, and that generated file is committed. Never
another test file's spec, never a shared list.

```dart
// test/services/carina_http_client_test.dart — illustrative, Phase 7
import 'package:http/http.dart' as http;
import 'package:mockito/annotations.dart';

import 'carina_http_client_test.mocks.dart';

@GenerateMocks([http.Client])
void main() {
  // …
}
```

Regenerate from the package root:

```sh
dart run build_runner build --delete-conflicting-outputs
```

Use `@GenerateMocks`, not `@GenerateNiceMocks`. Rule 2 already limits mockito to
interaction tests, and in an interaction test an unstubbed call is the defect
you want loud rather than a silently-defaulted return.

**4. The first phase that needs a generated mock brings the tooling.** That was
Phase 6, whose Firebase adapters wrap five SDK types carina does not own: it
added `mockito` and `build_runner` to `dev_dependencies`. No analyzer exclusion
was needed — the generated files analyse clean under carina's lints, so
`**/*.mocks.dart` is covered like any other file and stays that way unless a
future generator output proves otherwise.

`build_runner` is pinned below 2.11. From 2.11 it AOT-compiles its build
script, and `dart compile` refuses any package graph carrying a build hook —
`path_provider_foundation` ships one through `objective_c`, so every build
fails with "Failed to compile build script". 2.10's JIT path has no such
restriction. The pubspec carries the same note and the condition for lifting it.

### Enforcement

[`mock_convention.dart`](../../packages/carina/test/helpers/mock_convention.dart) checks the
tree on every `flutter test`, through
[`mock_convention_test.dart`](../../packages/carina/test/helpers/mock_convention_test.dart).
Four rules, in the order it reports them:

1. no directory segment named `mocks`;
2. no file named `mocks.dart`;
3. a generation spec only inside a `*_test.dart`;
4. every `X.mocks.dart` has its generator `X.dart` beside it.

Rule 4 is the one that earns its keep. `build_runner` does not delete generated
output when the spec that produced it moves, so a rename leaves a stale file
that keeps compiling against types nothing asserts any more.

## Mounting a widget test

A **new** widget test mounts through `pumpCarinaApp`
([`carina_test_app.dart`](../../packages/carina/test/helpers/carina_test_app.dart), landed in
Phase 3; Phase 11 adds `CarinaLocalizations.delegate` to it). A **ported**
donor suite keeps the donor's own inline mount, unchanged.

That second half is not a style exemption. A ported test is a regression oracle
only while it stays literal: the four mechanical edits (import path, domain
vocabulary, helper names, file name) are what preserve the oracle, and
rewriting how the suite mounts is a fifth edit that forfeits it. If a port only
passes after you change its mount, the port is wrong — fix the code under test.

## The recorded OPDS archive

[`test/opds/opds_fixture_catalog.dart`](../../packages/carina/test/opds/opds_fixture_catalog.dart)
serves `test/fixtures/opds/` — real responses, recorded from live catalogs —
either straight off disk (`readFixtureString`, `recordedText`) or through a
`MockClient` wired into an `OpdsCatalogSource` (`OpdsFixtureCatalog.install`),
which fails the test by name when something asks for a response nobody
recorded.

**The archive is read under whatever dialect the case registers, and the
package registers only its own standard reading.** The bodies came from one
catalog, but what carina asserts about them is what any OPDS parser must get
right: no entry dropped, no href left relative, a declared language on the
entry that declared it. A rule that holds only under one catalog's reading
belongs to the app that owns that reading — fablum asserts the Gutenberg ones
over its own copy of this archive, in
`test/features/opds/services/parsers/`.

A case that needs two readings to prove a dialect was *selected* uses
[`second_entry_dialect.dart`](../../packages/carina/test/opds/second_entry_dialect.dart), a
test-only reading that names no catalog, or `UnreadableDialect` beside it when
the case needs one reading to fail.

## Still owed

These do not exist yet. Each is left to the phase that brings the dependency or
the type it needs; do not write an early version somewhere else.

| Helper | Lands in | At |
|---|---|---|
| `http.Response` / `http.StreamedResponse` builders | Phase 7, with the `http` dependency | `test/helpers/http_responses.dart` |
| `sqflite_common_ffi` init and in-memory database open | Phase 15 | `test/helpers/in_memory_database.dart` |
| Grid tile geometry (`visibleTiles`, `columns`, grid chrome) | Phase 17 | `test/helpers/collection_grid_tiles.dart` |
