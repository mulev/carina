# carina-t31 — the doctor stops contradicting sync

**Status:** ✅ COMPLETED — 2026-10-27

Bead `carina-t31`, two findings both migrations hit (komiro finding 11,
fablum stage E finding 6):

1. `carina doctor` warned an app to delete the `flutter_launcher_icons` and
   `flutter_native_splash` blocks that `carina sync` had just written, so
   `doctor` could never come back clean on a synced app. The wiring check fired
   on the block's *presence*.
2. `carina sync`'s stale scan reported `prod.xcscheme` and `fixtures.xcscheme`
   as donor leftovers. They are the app's own Flutter flavors.

This bead has no slice file — the title plus the two cases is the spec — so the
required gate artifact lives here.

## Implementation Progress

- [x] Test first, case 1: `accepts a tree carina sync just wrote` in
      `packages/carina_cli/test/carina_cli_integration_test.dart` runs `generate`,
      `sync` and `doctor` over the sample app, asserts `sync` projected both
      blocks, and requires `doctor` to exit 0 printing `no problems found` with
      no rendered finding at all (every finding, warnings included, renders a
      `fix:` line). Confirmed failing before the fix.
- [x] Resolution for case 1: the check compares the block's **shape** against
      what `carina.yaml` projects, instead of its presence. A pubspec block
      equal to the projection is sync's own output and is silent; one that
      differs is drift the next sync overwrites, so it stays a warning and its
      fix is now `carina sync` rather than "delete the block". A block
      `carina.yaml` leaves empty is silent too: `PubspecTarget` does not write
      it, so carina does not own it.
- [x] Test first, case 2, both directions:
      `leaves a scheme named for a flavor the project declares` and
      `reports a scheme named for an app the project is not` in
      `packages/carina_cli/test/sync/stale_identity_scan_test.dart`. The second copies
      the donor's own scheme bytes under the name `fablum.xcscheme`, so the
      case proves the decision is made on the name against the declared flavor
      set, not on the file's contents. Confirmed failing before the fix.
- [x] Resolution for case 2: `StaleIdentityScan` reads the flavors the app's
      own Xcode projects declare — the `Debug-`, `Release-` and `Profile-`
      build configurations in `ios/` and `macos/` `project.pbxproj` — and
      excuses a generated name that matches one.
- [x] Fixture tree gained the two schemes the real app ships, so every scan
      case is a regression oracle for this. The fixture's `project.pbxproj`
      already declared `Debug-prod`, `Debug-fixtures` and their four siblings;
      `returns empty on a tree whose identity is consistent` failed on the new
      files before the fix and passes after.
- [x] `docs/04-development/cli.md` — the doctor's sample output, the wiring
      table row and why presence was the wrong test.
- [x] `docs/04-development/sync.md` — flavor schemes under **Orphan files**.
- [x] `CHANGELOG.md` — one entry per case.
- [x] `cd carina_cli && dart test` — 262 cases, all passing (257 before, +5
      new).
- [x] Idempotency intact: `run 2 changes nothing run 1 did not already change`
      and `a tree already in sync is not reopened for writing` both pass, and
      the positive control (`afterFirst, isNot(pristine)`) still proves run 1
      writes.

## Files Modified

- `packages/carina_cli/lib/src/doctor/wiring_checks.dart` (150 lines) — the icon and
  splash check compares the projected block instead of its presence;
  `_sameValue` walks a `package:yaml` node against the plain value
  `carina.yaml` parsed.
- `packages/carina_cli/lib/src/sync/stale_identity_scan.dart` (169 lines) —
  `_declaredFlavors` reads the flavor build configurations out of the Xcode
  projects; a generated name matching one is not a leftover.
- `packages/carina_cli/test/carina_cli_integration_test.dart` (86 lines) — the
  `generate` + `sync` + `doctor` case.
- `packages/carina_cli/test/doctor/wiring_checks_test.dart` (126 lines) — drift case,
  synced-tree case, undeclared-block case.
- `packages/carina_cli/test/doctor/doctor_finding_test.dart` (52 lines) — the render
  sample now carries the warning the tool emits.
- `packages/carina_cli/test/sync/stale_identity_scan_test.dart` (124 lines) — both
  flavor directions.
- `docs/04-development/cli.md`, `docs/04-development/sync.md`, `CHANGELOG.md`.

## Files Created

- `packages/carina_cli/test/fixtures/app_tree/ios/Runner.xcodeproj/xcshareddata/xcschemes/prod.xcscheme`
  (38 lines) — the app's own `prod` flavor scheme.
- `packages/carina_cli/test/fixtures/app_tree/ios/Runner.xcodeproj/xcshareddata/xcschemes/fixtures.xcscheme`
  (38 lines) — the app's own `fixtures` flavor scheme.

## Architecture Gate Results — carina-t31 — 2026-10-27

```
[arch-gate] file=carina_cli/lib/src/doctor/wiring_checks.dart LOC=PASS(150) SHIM=PASS(0/150) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/lib/src/sync/stale_identity_scan.dart LOC=PASS(169) SHIM=PASS(0/169) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/test/carina_cli_integration_test.dart LOC=PASS(86) SHIM=PASS(0/86) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/test/doctor/wiring_checks_test.dart LOC=PASS(126) SHIM=PASS(0/126) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/test/doctor/doctor_finding_test.dart LOC=PASS(52) SHIM=PASS(0/52) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/test/sync/stale_identity_scan_test.dart LOC=PASS(124) SHIM=PASS(0/124) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

The two `.xcscheme` fixtures are XML the helper script does not cover: 38
non-blank lines each, `SHIM=MANUAL` after reading them — they are Xcode scheme
documents, not code. `docs/04-development/cli.md`, `docs/04-development/sync.md`,
`CHANGELOG.md` and this file are prose, outside the LOC signal entirely.

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|---|---|---|---|---|---|---|---|
| `packages/carina_cli/lib/src/doctor/wiring_checks.dart` | PASS(150) | PASS | PASS — reports the subsystems, delegates, generated files and pubspec blocks an app has not wired to its `carina.yaml` | PASS — checked: `_matches`, `DeepCollectionEquality`, `MapEquality`, `_plain`; the only near-neighbour is `shot_device_scan.dart`'s unrelated device `_matches`, so the new helper is named `_sameValue`, and no package dependency was added for an equality one branch needs | PASS — 3: `schema/carina_yaml`, `doctor/doctor_finding`, `doctor/target_app` | PASS — `wiring_checks_test.dart` drives it over per-case temp copies of the sample app; no globals, no static patching | PASS |
| `packages/carina_cli/lib/src/sync/stale_identity_scan.dart` | PASS(169) | PASS | PASS — reports artifacts that still carry an identity the app has left behind | PASS — checked: `flavor`, `productFlavors`, `xcscheme`, `Debug-`; nothing in the CLI read flavors before, and the scan already owned the orphan-name rule this extends | PASS — 3: `doctor/target_app`, `schema/carina_yaml`, `sync/sync_report` | PASS — `stale_identity_scan_test.dart` runs it over a temp copy of the fixture tree with its own tear-down | PASS |
| `packages/carina_cli/test/carina_cli_integration_test.dart` | PASS(86) | PASS | PASS — drives `generate`, `sync` and `doctor` through the real command runner | PASS — checked: `runCarina`, `copySampleApp`; both come from `test/helpers/sample_app.dart` | PASS — 2: `doctor/target_app`, `test/helpers/sample_app` | PASS — each case copies the fixture into a temp dir, captures printed output through a zone | PASS |
| `packages/carina_cli/test/doctor/wiring_checks_test.dart` | PASS(126) | PASS | PASS — exercises `checkWiring` against a generated sample app | PASS — checked: `_generatedSampleApp`, `editFile`, `runCarina`; the new cases reuse all three | PASS — 4: `doctor/wiring_checks`, `doctor/target_app`, `schema/carina_yaml`, `test/helpers/sample_app` | PASS — per-case temp copies, no shared state | PASS |
| `packages/carina_cli/test/doctor/doctor_finding_test.dart` | PASS(52) | PASS | PASS — asserts how a finding renders | PASS — checked: `render`, `DoctorFinding.warning`; the sample now quotes the warning the tool emits rather than one it no longer does | PASS — 1: `doctor/doctor_finding` | PASS — pure, no filesystem | PASS |
| `packages/carina_cli/test/sync/stale_identity_scan_test.dart` | PASS(124) | PASS | PASS — exercises the stale scan over a renamed fixture tree | PASS — checked: `scanAfterRename`, `copyAppTree`, `renameToKomiro`; the two new cases reuse the group's own helpers | PASS — 4: `sync/stale_identity_scan`, `sync/identity_sync`, `sync/sync_report`, `test/helpers/sample_app` | PASS — temp copy per case with tear-down | PASS |
| `…/xcschemes/prod.xcscheme`, `…/xcschemes/fixtures.xcscheme` | N/A (38 lines of XML each) | MANUAL — read: Xcode scheme documents, no exports | PASS — each is one flavor's scheme, as Xcode writes it | PASS — the fixture tree had no schemes; these are the two the real app ships | N/A | PASS — read only by the scan under test | PASS |
| `docs/04-development/cli.md`, `docs/04-development/sync.md`, `CHANGELOG.md` | N/A (prose) | N/A | PASS — `cli.md` documents the doctor, `sync.md` the writers and the stale scan | PASS — each statement lives in exactly one of them | N/A | N/A | PASS |

**Companion-skill status:**
- `code-simplifier`: skipped — no subagent mechanism in worker session; rung 1
  has no candidate on this harness's roster and rung 2 is unavailable
  (`code-simplifier` → `Unknown agent`, `task` → `Cannot spawn`). Local
  checklist applied instead: no dead code left (`_duplicateIdentityFindings`
  was replaced, not kept beside its successor), no new dependency for the
  deep comparison, the list branch collapsed onto `Iterable.indexed`, the
  helper renamed off a colliding private name, and every new test case reuses
  the existing fixture helpers rather than building a tree of its own. Changed
  test files re-run after: 139 cases across `test/doctor`, `test/sync` and the
  CLI integration suite, green.
- `code-review`: deferred to Step 5 — owner: parent session.

### Validation

```
verify: validate: phase-exit verified from ./ledger — commit 7e602e3, rows static,tests, run 2026-10-27T07:48:05Z .. 2026-10-27T07:53:52Z
ledger: 42f21b7 — the commit carrying `ledger`; full rows: `git show 42f21b7:ledger`
```

**Overall:** PASS

## carina-jxu.2 — the doctor runs the stale scan

**Status:** ✅ COMPLETED — 2026-11-05

The same gate, from the other side. `carina doctor` had no Kotlin rule and no
stale rule at all, so sync could report an orphan source directory on a tree
the doctor called clean a second later. The slice is
`project_plans/carina/todo/carina_fix_packaged_kotlin_unit_test/phase_2_doctor_stale_scan.md`;
this file records that the gate closed again and what it took.

- `lib/src/doctor/stale_identity_checks.dart` runs `StaleIdentityScan` — the
  scan, not a second implementation of it — and renders each artifact as a
  warning carrying the scan's own path, detail and fix. Warning, never error,
  for the reason `SyncReport.exitCode` already gives.
- `test/doctor/stale_identity_checks_test.dart` asserts the findings against
  the scan's own output rather than against literal strings. A literal would
  keep passing while the two commands drifted apart, which is the defect.
- A Kotlin directory holding no package read as `holds the . package`, because
  `p.relative` yields `.`. It now reads `holds no package`.
- `test/carina_cli_integration_test.dart` gained the agreement case: one tree,
  `sync --dry-run` reporting nothing stale and nothing pending, `doctor`
  printing `no problems found`. `accepts a tree carina sync just wrote`, which
  requires the doctor to render no `fix:` line at all, stayed green untouched.
- `test/integration/carina_new_validates_test.dart` asserts the dry run finds
  nothing stale on a real `carina new` app, beside the `_doctorIsClean` both
  cases already ran.
- Neither tree the suite stands on needed a fixture fix this time: `example/`
  and `test/fixtures/sample_app` were already clean under the new check.

