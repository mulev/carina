# Adoption State Seams — Architecture Gate

The bead `carina-nwm` (sort keys an app already ships, migrations an app
already ran) carries no slice file, so its architecture gate block lives here.

## Architecture Gate Results — carina-nwm — 2026-10-27

Banner (one line per file, captured from `run_arch_gate.py --max-loc 300`):

```
[arch-gate] file=lib/src/collection/collection_sort_preferences.dart LOC=PASS(47) SHIM=PASS(0/47) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/bootstrap/carina_startup_migrations.dart LOC=PASS(51) SHIM=PASS(0/51) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/collection/collection_sort_preferences_test.dart LOC=PASS(216) SHIM=PASS(0/216) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/bootstrap/carina_startup_migrations_test.dart LOC=PASS(197) SHIM=PASS(0/197) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|------|-----|------|-----|-----|-------------------------------|------|---------|
| `lib/src/collection/collection_sort_preferences.dart` | PASS(47) | PASS | PASS — keeps one collection's sort in shared preferences; the two new knobs only name the keys it already wrote | PASS — checked: `keyPrefix`, `_fieldKey`, `_directionKey`; the derived defaults stay the single source of the key shape, the overrides fall back to them | PASS — 1: `collection/collection_sort.dart`, plus the `shared_preferences` package | PASS — `test/collection/collection_sort_preferences_test.dart` drives it through `setMockInitialValues`, no platform channel; the controller suite's `implements` fake still compiles untouched | PASS |
| `lib/src/bootstrap/carina_startup_migrations.dart` | PASS(51) | PASS | PASS — runs each declared pass once; `alreadyRan` is one more source for the same run-once question the class already owned | PASS — checked: `hasRun`, `_prefsHasRun`, `markRun`; `alreadyRan` reuses the existing ledger write rather than adding a second flag store | PASS — 0 foreign modules: closures plus the `shared_preferences` package | PASS — `test/bootstrap/carina_startup_migrations_test.dart` injects `hasRun`/`markRun` or uses the mocked prefs store | PASS |
| `test/collection/collection_sort_preferences_test.dart` | PASS(216) | PASS | PASS — covers `CollectionSortPreferences` only | PASS — checked: `library_sort`, `setMockInitialValues`; the legacy key map is one private tear-off, used by both new cases | PASS — exercises the one class | PASS — mock values set per test, store cleared in `tearDown` | PASS |
| `test/bootstrap/carina_startup_migrations_test.dart` | PASS(197) | PASS | PASS — covers `CarinaStartupMigrations.runPending` only | PASS — checked: `cover_format`, `setMockInitialValues`; reuses the existing `cover_format_v1` fixture id | PASS — exercises the one runner | PASS — no globals; the legacy flag is a mocked preference, not a static | PASS |

Markdown changed in this bead (`CHANGELOG.md`,
`docs/02-architecture/bootstrap.md`,
`docs/04-collection/collection-chrome.md`, `docs/migration/komiro.md`, this
file) is prose and outside the LOC signal.

**Companion-skill status:**
- `code-simplifier`: skipped — no subagent mechanism in worker session.
  Compensating local checklist: the diff adds two nullable fields with
  fallbacks to the existing derived keys, one nullable callback plus one
  branch in the runner's loop, and four tests. No dead code, no new helper
  duplicating an existing one (`ThemePreferenceService` was read first and
  stays the repo's one-key convention), no abstraction for a single caller,
  and no key-mapping value type invented where two optional parameters carry
  the whole case.
- `code-review`: deferred to Step 5 — the parent session owns it.

### Bug Round 1 — `implements CollectionSortPreferences` broke — resolved

The first `phase-exit` run came back `static FAIL` / `tests FAIL` on one
cause: `fieldKey` and `directionKey` had landed as public fields, which put
them in the class's implicit interface, and
`test/collection/collection_sort_controller_test.dart`'s hand-written
`FakeSortPreferences implements CollectionSortPreferences` stopped compiling
(`non_abstract_class_inherits_abstract_member`). Every adopter's fake would
have paid the same tax, so the fix is the root one rather than two getters in
the fake: both knobs are now private fields set from constructor parameters of
the same name. The interface is byte-for-byte what it was, the fake is
untouched, and the call sites read identically.

### Validation

```
verify: validate: phase-exit verified from ./ledger — commit f45c2db, rows static,tests, run 2026-10-27T03:19:17Z .. 2026-10-27T03:23:10Z
ledger: 57e2375 — the commit carrying `ledger`; full rows: `git show 57e2375:ledger`
```

**Overall:** PASS
