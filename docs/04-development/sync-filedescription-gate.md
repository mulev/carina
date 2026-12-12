# carina-uih — FileDescription takes the display name

**Status:** ✅ COMPLETED — 2026-10-26

Bead `carina-uih`: `carina sync` wrote `app.description` into the Windows
`Runner.rc` `FileDescription` value. `flutter create`'s own template puts the
project's name there, beside `InternalName` and `ProductName`, and both donor
apps ship the name — so an app whose description is a tagline got the tagline
in its Windows file metadata. The komiro migration surfaced it: the value went
from `"Komiro"` to `"Komiro: Manga & Comics Reader"` and broke komiro's
identity test. `FileDescription` now reads `app.display_name`. `CompanyName`,
`LegalCopyright` and `ProductName` are unchanged.

This bead has no slice file — the title is the spec — so the required gate
artifact lives here.

## Implementation Progress

- [x] Test first: `writes the display name into FileDescription, not the description`
      asserts the fixture's `display_name` and `description` differ, that the
      resource carries the display name, and that the description is absent.
      Confirmed failing before the fix.
- [x] `FileDescription` maps to `identity.displayName` in `WindowsTarget.apply`.
- [x] `writes all six version-block values, com.example included` updated to the
      new expected value.
- [x] Key map in `docs/04-development/sync.md` updated.
- [x] `cd carina_cli && dart test` — 257 cases, all passing (256 before, +1 new).
- [x] Idempotency intact: `a second run produces no writes` passes, and the
      integration suite's positive control still proves run 1 writes.

## Files Modified

- `packages/carina_cli/lib/src/sync/windows_target.dart` (78 lines) — `FileDescription`
  now reads `app.display_name`.
- `packages/carina_cli/test/sync/windows_target_test.dart` (77 lines) — regression case
  distinguishing display name from description; six-value case updated.
- `docs/04-development/sync.md` — Windows key map row for `FileDescription`.

## Bug Round 1: `dart format` rejected the new test case — 2026-10-26

### Root Cause
The new case's `test(...)` header ran past the formatter's line width, so
`phase-exit`'s `static` row (`dart format --set-exit-if-changed`) reported
`Formatted 801 files (1 changed)` and FAILed.

### Fix
- [x] `dart format packages/carina_cli/test/sync/windows_target_test.dart` — the test
      name moved onto its own argument line.

### Verification
- [x] `dart test test/sync/windows_target_test.dart` — 6 cases green after the
      reformat.
- [x] Whole `phase-exit` stage re-run: `static PASS`, `tests PASS`.

## Architecture Gate Results — carina-uih — 2026-10-26

```
[arch-gate] file=carina_cli/lib/src/sync/windows_target.dart LOC=PASS(78) SHIM=PASS(0/78) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=carina_cli/test/sync/windows_target_test.dart LOC=PASS(72) SHIM=PASS(0/72) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

The banners were captured before Bug Round 1's reformat; the file is 77 lines
after it, still far under the limit. `docs/04-development/sync.md` and this file
are prose, which is outside the LOC signal entirely.

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|---|---|---|---|---|---|---|---|
| `packages/carina_cli/lib/src/sync/windows_target.dart` | PASS(78) | PASS | PASS — writes the declared app identity into the Windows runner's CMake, resource and main files | PASS — checked: `FileDescription`, `displayName`, `rewriteAssignment`; the existing `rewriteAssignment` and `FileEdit` do the writing, no helper added | PASS — 5: `doctor/target_app`, `schema/carina_yaml`, `sync/assignment_rewrite`, `sync/copyright_line`, `sync/file_edit` (plus the `sync/sync_target` interface it implements and `sync/sync_report` for the return type) | PASS — `windows_target_test.dart` drives it over a per-case temp copy of the fixture tree; no globals, no static patching | PASS |
| `packages/carina_cli/test/sync/windows_target_test.dart` | PASS(72) | PASS | PASS — exercises `WindowsTarget` over the fixture app tree | PASS — checked: `FileDescription`, `Epub, PDF`; the new case is the only one asserting display name against description | PASS — 2: `sync/windows_target`, `test/helpers/sample_app` | PASS — each case copies the fixture into a temp dir with its own tear-down | PASS |
| `docs/04-development/sync.md` | N/A (prose) | N/A | PASS — documents what `carina sync` writes, per platform | PASS — the Windows key map is the single place this mapping is stated | N/A | N/A | PASS |

**Companion-skill status:**
- `code-simplifier`: skipped — no subagent mechanism in this worker session;
  rung 1 found no candidate on the dispatch roster and rung 2 is unavailable
  (`code-simplifier` → `Unknown agent`, `task` → `Cannot spawn`). Local
  checklist applied instead: the change is one map value, no dead code, no new
  helper (`rewriteAssignment` already carried the write), no added branch; the
  new case reuses `copyAppTree`/`renameToKomiro`/`configOf` from
  `test/helpers/sample_app.dart`. Changed test file re-run after.
- `code-review`: deferred to Step 5 — owner: parent session.

### Validation

```
verify: validate: phase-exit verified from ./ledger — commit 7fe6e6a, rows static,tests, run 2026-10-26T21:14:26Z .. 2026-10-26T21:25:39Z
ledger: 90e5c08 — the commit carrying `ledger`; full rows: `git show 90e5c08:ledger`
```

**Overall:** PASS
