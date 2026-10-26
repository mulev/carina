# Bootstrap Seams — Architecture Gate

The bead `carina-1ho` (debug-triggers seam, optional registration rollback)
carries no slice file, so its architecture gate block lives here.

## Architecture Gate Results — carina-1ho — 2026-10-26

Banner (one line per file, captured from `run_arch_gate.py --max-loc 300`):

```
[arch-gate] file=lib/src/bootstrap/carina_app.dart LOC=PASS(121) SHIM=PASS(0/121) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/bootstrap/carina_config.dart LOC=PASS(44) SHIM=PASS(0/44) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=lib/src/bootstrap/carina_registry.dart LOC=PASS(33) SHIM=PASS(0/33) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/bootstrap/carina_app_test.dart LOC=PASS(269) SHIM=PASS(0/269) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
[arch-gate] file=test/bootstrap/carina_registry_test.dart LOC=PASS(119) SHIM=PASS(0/119) DEPS=MANUAL SRP=MANUAL DRY=MANUAL TEST=MANUAL
```

| File | LOC | SHIM | SRP | DRY | DEPS (foreign modules touched) | TEST | Overall |
|------|-----|------|-----|-----|-------------------------------|------|---------|
| `lib/src/bootstrap/carina_app.dart` | PASS(121) | PASS | PASS — mounts the running shell from a `CarinaConfig` | PASS — checked: `debugTriggers`, `_debugTriggers`, `receiveBroadcastStream` | PASS — 5: debug, design_system/theme, observability, services (locale, theme mode), utils | PASS — `test/bootstrap/carina_app_test.dart` pumps the widget; the one platform channel it needs is mocked per test | PASS |
| `lib/src/bootstrap/carina_config.dart` | PASS(44) | PASS | PASS — holds what an app hands carina at boot | PASS — checked: `debugTriggers`, `triggers`, `Stream<void>` | PASS — 3: debug, design_system/theme, bootstrap siblings | PASS — plain value type, constructed directly in tests | PASS |
| `lib/src/bootstrap/carina_registry.dart` | PASS(33) | PASS | PASS — applies a list of registrations all or nothing | PASS — checked: `rollback`, `CarinaRegistration` | PASS — 0 foreign modules: closures only | PASS — `test/bootstrap/carina_registry_test.dart` drives it with recording closures, no globals | PASS |
| `test/bootstrap/carina_app_test.dart` | PASS(269) | PASS | PASS — covers the shell's splash gate, wiring, overlays and migrations | PASS — checked: `setMockMethodCallHandler` (existing uses target `SystemChannels.platform`, not the shake channel) | PASS — exercises `CarinaApp` only | PASS — mock messenger handler is registered and removed per test | PASS |
| `test/bootstrap/carina_registry_test.dart` | PASS(119) | PASS | PASS — covers `CarinaRegistry.register` | PASS — checked: `_recording`, `rollback` | PASS — exercises `CarinaRegistry` only | PASS — no globals, no static patching | PASS |

Markdown changed in this bead (`CHANGELOG.md`,
`docs/02-architecture/bootstrap.md`, `docs/04-development/debug-tools.md`, this
file) is prose and outside the LOC signal.

**Companion-skill status:**
- `code-simplifier`: skipped — no subagent mechanism in worker session.
  Compensating local checklist: the diff adds one spread element, one config
  field, one nullable field plus a `?.call()`, and two tests; no dead code, no
  new helper duplicating an existing one (the `setMockMethodCallHandler` grep
  above), no branch collapsed away, and no abstraction added for a single
  caller.
- `code-review`: deferred to Step 5 — the parent session owns it.

### Validation

```
verify: validate: phase-exit verified from ./ledger — commit 8f352d9, rows static,tests, run 2026-10-26T21:02:18Z .. 2026-10-26T21:04:56Z
ledger: cb7b46f — the commit carrying `ledger`; full rows: `git show cb7b46f:ledger`
```

**Overall:** PASS
