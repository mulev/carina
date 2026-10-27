# Entitlement and Guidance State Keys — Architecture Gate

The bead `carina-0d2` (the entitlement flag and the guidance prefixes an app
already ships) carries no slice file, so its architecture gate block lives
here, next to `adoption-state-gate.md`.

## Architecture Gate Results — carina-0d2 — 2026-10-27

Banner (one line per file, captured from `run_arch_gate.py --max-loc 300`):

```
[arch-gate] file=lib/src/monetization/stored_entitlement.dart LOC=PASS(43) SHIM=PASS(0/43) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/guidance/guidance_ledger.dart LOC=PASS(78) SHIM=PASS(0/78) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/guidance/guidance_progress_tracker.dart LOC=PASS(74) SHIM=PASS(0/74) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/monetization/stored_entitlement_test.dart LOC=PASS(140) SHIM=PASS(0/140) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/guidance/guidance_ledger_test.dart LOC=PASS(179) SHIM=PASS(0/179) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/guidance/guidance_progress_tracker_test.dart LOC=PASS(221) SHIM=PASS(0/221) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|------|-----|------|-----|-----|-------------------------------|------|---------|
| `lib/src/monetization/stored_entitlement.dart` | PASS(43) | PASS | PASS — keeps one granted entitlement in shared preferences; `key` only names the flag it already wrote | PASS — checked: `carina_entitled`, `_key`, `keyPrefix`; the default is the one the class already used and no second key store appears | PASS — 1: `monetization/entitlement.dart`, plus the `shared_preferences` package | PASS — `test/monetization/stored_entitlement_test.dart` drives it through `setMockInitialValues`, no platform channel; `implements CarinaEntitlement` is untouched because `_key` is private | PASS |
| `lib/src/guidance/guidance_ledger.dart` | PASS(78) | PASS | PASS — remembers per lesson whether it was offered, taught or retired; the three prefixes only name the keys it already wrote | PASS — checked: `carina_guidance_`, `_shownPrefix`, `offeredPrefix`; the three constants became three fields, nothing was duplicated | PASS — 2: `guidance/guidance_lesson.dart`, `guidance/guidance_surface.dart`, plus the `shared_preferences` package | PASS — `test/guidance/guidance_ledger_test.dart` uses mocked preferences only; the engine suite's `FakeGuidanceLedger implements GuidanceLedger` still compiles untouched because all three fields are private | PASS |
| `lib/src/guidance/guidance_progress_tracker.dart` | PASS(74) | PASS | PASS — counts the behaviour that earns a lesson; the three prefixes only name the keys it already wrote | PASS — checked: `carina_guidance_counter_`, `_usedPrefix`, `statePrefix`; the used-first branch replaces the old ordering rather than adding a second resolver | PASS — 1: `guidance/guidance_progress.dart`, plus the `shared_preferences` package | PASS — `test/guidance/guidance_progress_tracker_test.dart` uses mocked preferences and a local `ValueNotifier`; no global setup, and the host suite's `implements` fake is unaffected | PASS |
| `test/monetization/stored_entitlement_test.dart` | PASS(140) | PASS | PASS — covers `StoredEntitlement` only | PASS — checked: `premium_unlocked`, `setMockInitialValues`; the new group reuses the file's existing `setUp`/`tearDown` store handling | PASS — exercises the one class | PASS — mock values set per test, store cleared in `tearDown` | PASS |
| `test/guidance/guidance_ledger_test.dart` | PASS(179) | PASS | PASS — covers `GuidanceLedger` only | PASS — checked: `tip_shown_`, `setMockInitialValues`; the legacy ledger is one local tear-off shared by both new cases | PASS — exercises the one class | PASS — mocked preferences per test, no statics | PASS |
| `test/guidance/guidance_progress_tracker_test.dart` | PASS(221) | PASS | PASS — covers `GuidanceProgressTracker` only | PASS — checked: `tip_progress_`, `setMockInitialValues`; the legacy tracker is one local tear-off shared by all three new cases | PASS — exercises the one class | PASS — mocked preferences per test, no statics | PASS |

Markdown changed in this bead (`CHANGELOG.md`,
`docs/02-architecture/monetization.md`, `docs/02-architecture/guidance.md`,
`docs/migration/komiro.md`, this file) is prose and outside the LOC signal.

**Companion-skill status:**
- `code-simplifier`: skipped — no subagent mechanism in worker session.
  Compensating local checklist: the diff adds seven optional parameters
  backed by private fields, converts six `static const` prefixes into fields
  of the same name so no body changed, reorders one `if`/`else if` chain, and
  adds seven tests. No dead code, no helper duplicating an existing one (the
  `carina-nwm` seams were read first and this follows their shape rather than
  inventing a key-map type), no abstraction for a single caller, and no
  plumbing through `CarinaConfig` for a value each class already takes at
  construction.
- `code-review`: deferred to Step 5 — the parent session owns it.

### Validation

```
verify: validate: phase-exit verified from ./ledger — commit dad3409, rows static,tests, run 2026-10-27T06:49:40Z .. 2026-10-27T06:55:21Z
ledger: 2bdbfce — the commit carrying `ledger`; full rows: `git show 2bdbfce:ledger`
```

Rows: `static PASS`, `tests PASS` (4013 cases, one skipped). No Bug Round and
no Refactoring Round: the `implements` trap `carina-nwm` hit was avoided by
making every new field private from the first edit.

**Overall:** PASS
