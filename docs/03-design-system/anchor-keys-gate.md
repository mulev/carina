# Guidance anchor keys — execution record

Gate record for `carina-ocr`, the bead that gave the design system the anchors a
guidance spotlight needs. There is no plan file for it — the bead's title is the
whole spec — so the `## Architecture Gate Results` block the execute skill
requires lives here.

## Implementation Progress

- [x] `CarinaFab.mainFabKey` keys the main button alone
- [x] `CarinaFab.forceExpanded` shows the action rows with no user tap
- [x] `CarinaFabAction.actionKey` keys one action row
- [x] `CarinaAppBar.searchButtonKey` keys the search toggle
- [x] `docs/03-design-system/components.md` and `CHANGELOG.md` record all four

## Refactoring Round 1: fab_test.dart over the LOC signal — 2026-10-26

### Violation

- File: `test/design_system/components/fab_test.dart` — 378 LOC (limit: 300).
  279 at `badd83a`; the four anchor cases pushed it over.

### Split plan

- New module: `test/design_system/components/fab_anchors_test.dart` —
  responsibility: proves the FAB's guidance anchors resolve to the control they
  name.
- Code moved: the `CarinaFab guidance anchors` group, plus the three local
  helpers it uses (`pumpFab`, `tapMainButton`, `opacities`). The copies stay
  local: a shared helper file for two sibling suites is more machinery than the
  twelve lines it would save.

### Fix

- [x] Extracted the group to `fab_anchors_test.dart`
- [x] Re-ran both suites — green
- [x] Re-ran the architecture gate on both files — clean

### Verification

- [x] `fab_test.dart` is back to 279 LOC, its pre-existing figure
- [x] `fab_anchors_test.dart` is 136 LOC and runs without the parent suite

## Architecture Gate Results — carina-ocr — 2026-10-26

```
[arch-gate] file=lib/src/design_system/components/fab.dart LOC=PASS(199) SHIM=PASS(0/199) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/design_system/components/fab_action_row.dart LOC=PASS(105) SHIM=PASS(0/105) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/design_system/components/app_bar.dart LOC=PASS(195) SHIM=PASS(0/195) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/design_system/components/fab_test.dart LOC=PASS(279) SHIM=PASS(0/279) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/design_system/components/fab_anchors_test.dart LOC=PASS(136) SHIM=PASS(0/136) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/design_system/components/fab_action_row_test.dart LOC=PASS(220) SHIM=PASS(0/220) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/design_system/components/app_bar_test.dart LOC=PASS(272) SHIM=PASS(0/272) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|------|-----|------|-----|-----|-------------------------------|------|---------|
| `lib/src/design_system/components/fab.dart` | PASS(199) | PASS | PASS — renders a floating action button that may expand into a column of actions | PASS — checked: `GlobalKey`, `anchorKey`, `coverKey`, `firstCellKey`; reused the repo's `GlobalKey?` anchor convention rather than adding a second one | PASS — 2: `design_system/theme`, `design_system/components/fab_action_row` | PASS — widget tests pump it inside a plain `MaterialApp`, no globals | PASS |
| `lib/src/design_system/components/fab_action_row.dart` | PASS(105) | PASS | PASS — renders one expanded FAB action as a label pill beside a mini button | PASS — checked: `actionKey`; one call site keys the row it already builds | PASS — 2: `design_system/theme`, `design_system/components/fab` | PASS — `fab_action_row_test.dart` mounts it alone through `pumpCarinaApp` | PASS |
| `lib/src/design_system/components/app_bar.dart` | PASS(195) | PASS | PASS — renders the app bar in its standard, search or action mode | PASS — checked: `searchButtonKey`, `GlobalKey`; no existing key seam on this widget | PASS — 3: `design_system/theme`, `components/icon_button`, `components/search_field` | PASS — pumped inside `Scaffold(appBar:)`, no static patching | PASS |
| `test/design_system/components/fab_test.dart` | PASS(279) | PASS | PASS — proves the FAB's construction, expansion and action states | PASS — checked: helper names shared with the extracted suite | PASS — 1: `design_system` | PASS — self-contained helpers | PASS |
| `test/design_system/components/fab_anchors_test.dart` | PASS(136) | PASS | PASS — proves the FAB's guidance anchors resolve to the control they name | PASS — checked: `pumpFab`, `opacities`; local copies, twelve lines, no helper module earned | PASS — 1: `design_system` | PASS — runs standalone, no fixtures | PASS |
| `test/design_system/components/fab_action_row_test.dart` | PASS(220) | PASS | PASS — proves one action row's colour states, taps and anchor | PASS — checked: `pumpCarinaApp`, reused | PASS — 2: `design_system`, `test/helpers` | PASS — uses the shared mount helper | PASS |
| `test/design_system/components/app_bar_test.dart` | PASS(272) | PASS | PASS — proves the app bar's three modes, its search chrome and its anchor | PASS — checked: `wrap`, local to the file | PASS — 1: `design_system` | PASS — self-contained `wrap` helper | PASS |

**Companion-skill status:**

- `code-simplifier`: skipped — no subagent mechanism in worker session. The
  local checklist ran instead: no dead code, no single-use helper added
  (`_setOpen` and `_drive` each have two callers), no redundant branch, and the
  key parameters reuse the repo's existing `GlobalKey?` anchor convention
  instead of a new one. One redundant width assertion was dropped from the
  `mainFabKey` test. Both changed suites re-ran green afterwards.
- `code-review`: deferred to Step 5 — the parent session owns it.

### Validation

```
validate: phase-exit verified from ./ledger — commit badd83a, rows static,tests, run 2026-10-26T19:39:39Z .. 2026-10-26T19:49:29Z
ledger: 3844c7f — the commit carrying `ledger`; full rows: `git show 3844c7f:ledger`
```

**Overall:** PASS
