# Validators

Automated proof that a phase is finished. Three files sit at a repo's root and
answer one question — *what has this repo proved, when, and at which commit*:

| File | What it is | Owner |
|---|---|---|
| `validate` | The generic runner. Placed byte for byte, never edited per repo; `./validate version` prints the copy's stamp. | the skills repo |
| `validators.conf` | This repo's rules: which command runs at which stage. | human |
| `ledger` | Generated. The last run's provenance header and one line per row, written by `validate run`, read by `validate verify`, committed with the work it proves. | the runner |

The runner decides nothing and the config decides everything. `carina sync`
writes the runner and the test-rig scripts into an app, and deliberately never
writes `validators.conf`: the rows are the repo's own decision.

## The three stages

| Stage | Who runs it | When |
|---|---|---|
| `phase-exit` | whoever executed the phase | after the phase's work, before the plan update, the commit and the issue close |
| `finalize` | the main session | once per execution, over everything it changed |
| `user` | the user | never run automatically — recorded `PENDING-USER` and handed over with the exact command |

The stage column is the only tuning knob. A row too slow for every phase moves
to `finalize`; a row needing hardware nobody can guarantee moves to `user`.
There is no per-file conditioning — a Dart change breaks an iOS build often
enough that "I only touched Dart" is never a reason to skip a row.

## A row that did not run is a failed row

`validate` sees an exit code and nothing else, so this guarantee has to live in
the command. A runner that can skip part of its work **must** exit non-zero
when the skip was not asked for: "no device found", "no JDK", "wrong OS" mean
the check the stage promised did not execute. A skip the caller *requested* —
`--skip-ios`, an answered prompt — is a decision and may exit 0. Nothing else
may. `carina test` is built on that rule: `SuiteVerdict.notRun` reads as a skip
in the summary table and as a failure in the exit code, which is the pair a
single boolean cannot express.

The same rule applies to a check that cannot tell you it did not run. A gate
over an empty file list passes exactly as a gate over a clean tree does, which
is why `carina check static` exits 2 — not 0 — when no `.dart` file under a
package it was pointed at is either tracked or untracked-and-unignored.

## Carina's own rows

```
phase-exit | static | dart run packages/carina_cli/bin/carina.dart check static
phase-exit | tests  | cd packages/carina && flutter test
phase-exit | cli    | cd packages/carina_cli && dart test
phase-exit | shots  | cd packages/carina_shots && flutter test
phase-exit | firebase | cd packages/carina_firebase && flutter test
phase-exit | iap    | cd packages/carina_iap && flutter test
```

Six ids, each paired with a `finalize` row running the same command. The four
sibling packages have their own rows because `dart test` cannot resolve
`package:flutter` and `cd packages/carina && flutter test` does not reach a
sibling package — a test-runner problem, not a static-analysis one. The
`static` row is a single invocation over the whole checkout from the repo
root. The workspace root pubspec declares no Flutter dependency, so the
analyzer is `dart analyze`, and an experiment settled that it is enough: the
clean tree passes, and an unused import planted in
`packages/carina_iap/lib/carina_iap.dart` and in
`packages/carina/example/lib/main.dart` fails the row naming both files. The
root run covers every package, the example, `packages/carina_cli/` once it has
been through `dart pub get`, and `tool/`, so naming the packages separately
would analyze the same files six times for the same verdict.

## `carina check static`

The command behind the gate, and the subject of
[`04-development/cli.md`](../04-development/cli.md#carina-check-static):
format the `.dart` files git either tracks or does not ignore under a package,
then analyze the package.

**Why a named file set and not `.`.** `dart format` on Dart 3.12.2 honours no
exclude mechanism — not `analyzer:`, not `formatter:`. Since the SwiftPM move,
Flutter clones flutterfire into `build/ios/SourcePackages`; on fablum,
`dart format .` descended into 834 vendored files and reformatted 570 of them.
Naming the files git reports is the only lever that leaves the gate honest,
and `--exclude-standard` is the part that does the excluding: `build/` is
gitignored in every tree this runs on, so a source file that is merely
uncommitted is still checked while vendored Dart stays out. Carina has the
same latent bug — `example/build/` is not hidden — plus one
fablum does not: `packages/carina_cli/.bricks/` holds tracked mustache templates, and a
`.dart` file with mustache in a class name makes `dart format` exit 65. So the
set is filtered twice more: a path with a dotted segment is dropped
(`dart format` skips dotted directories by itself; `git ls-files` does not),
and so is a tracked path with no file on disk, which is a deleted file rather
than a formatting defect.

The consequence a reader has to know: **an ignored file is not checked.** A
new source file needs no `git add` to reach the gate — it reaches it the
moment it exists, which is how the gate stopped passing trees that fail the
moment a file is committed (`fablum-dl28`).

**Why the analyzer is chosen per package and formatting is not.** A package
whose `dependencies:` or `dev_dependencies:` resolve anything to `sdk: flutter`
cannot be analyzed by the pure-Dart analyzer, so it gets `flutter analyze` and
everything else gets `dart analyze` — one rule rather than a list of names that
would need keeping current. Formatting is an SDK-level operation that does not
branch: `dart format` is used for both.

**Why strictness has no toggle.** The analyzer always runs
`--fatal-infos --fatal-warnings`. Carina's rows already do; fablum's and
komiro's do not, while both repos run exactly those flags in CI on every push.
A gate looser than the merge check lets a phase pass locally and fail the job
that gates the merge, and a gate its own subject can relax proves nothing. If
an app ever genuinely needs the loose mode, that is an `addFlag` and a
conditional spread — adding it before a caller exists is a speculative
parameter.

## Reading the ledger

`./validate run <stage>` writes `ledger` at the repo root: one block, replacing
whatever was there. `./validate verify <stage>` takes no file argument — it
reads that block and asks whether it names this stage, whether every row's
stamp falls inside the run's own window, whether source has moved since the
commit carrying the ledger, and whether the stage gained rows afterwards.

- Commit `ledger` in the same commit as the work it proves. The commit carrying
  it is the anchor staleness is measured from, so a ledger amended in later
  no longer matches the code it claims.
- A `DRIFT` line means the config gained a row after that run — normal growth,
  reported and not a failure. Never re-run a stage to refresh a stamp.
- A failing run keeps every row's full output in the directory its header's
  `log=` names; a green run keeps nothing. Read that directory to diagnose a
  red row, never the ledger's one-line summary.
- `git log -p ledger` is the repo's whole validation history, which is why the
  file holds exactly one block and never grows.

Exit 0 means every row passed. Exit 1 is a failed or mis-stamped row — fix the
code and re-run the **whole** stage. Exit 2 is a configuration error, which no
amount of re-running fixes.

The full doctrine, the recipes for other stacks and the positive-control
pattern are in the skills repo's `_shared/validators.md`.
