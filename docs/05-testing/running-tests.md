# Running tests

`carina test` is the one entry point to an app's suites. Four subcommands, one
set of rules:

| Command | Runs | Needs |
|---|---|---|
| `carina test unit` | `flutter test` | nothing but a resolved tree |
| `carina test native` | Gradle (Kotlin/JVM) and XCTest (Swift) | a JDK 17+, Xcode and a simulator |
| `carina test integration` | the device-bound app flows | a device per declared platform |
| `carina test all` | all three, fastest first | whatever the suites it dispatches need |

Every flag of every subcommand is in
[`04-development/cli.md`](../04-development/cli.md#carina-test-unit); the
device-bound suite's two phases and its device rules are in
[integration-tests.md](integration-tests.md). This page is the part that is
not any one subcommand's: how a run is ordered, what its exit code means,
where its output goes, and which rows an app's `validators.conf` should carry.

## One run, three suites, in order

`carina test all` dispatches unit → native → integration and stops for
nothing in between. Fastest first, so a unit failure lands before a Gradle
daemon has started.

The suites are **serial**, and that is deliberate. `--parallel` runs the
Android and iOS branches *inside* a suite concurrently; it never overlaps the
suites themselves, because they contend for the same simulator and the same
Gradle daemon — two at once is slower and flakier than one after the other.

A failing suite does **not** stop the ones after it. One run should tell you
everything that is broken, not the first thing. `--fail-fast` changes that,
and the suites that never got their turn still appear in the table, as
`SKIP (fail-fast)` rows rather than as silence.

Dependencies resolve **once per invocation**, shared by all three suites: a
tracked `pubspec.lock` is resolved strictly against itself, an untracked one
is not resolved at all, and every suite then runs with `--no-pub`. A refused
resolution aborts the run before any suite spawns and reports as a failure.

## A suite that could not run is a failure

Only a skip **you asked for** exits 0 — `--skip-ios`, `--unit-only`,
`--fail-fast`'s fallout. Everything else that leaves a suite unrun is a
failure that names what would make the next run work:

| Looks like | Row | Exit |
|---|---|---|
| `--skip-native`, `--unit-only` | `‣ SKIP … (--skip)` | 0 |
| every platform of a suite skipped — `carina test all --skip-android --skip-ios` | `‣ SKIP … (Android: --skip-android; iOS: --skip-ios)` | 0, and the verdict line names only the suites that ran |
| an earlier suite failed under `--fail-fast` | `‣ SKIP … (fail-fast)` | 1, from the suite that failed |
| no JDK 17+, no Gradle wrapper, no Xcode, no simulator | `✘ FAIL` with the remedy | 1 |
| a declared platform with no device, a simulator that would not boot | `✘ FAIL` with the remedy | 1 |
| a suite that outran its timeout | `‣ SKIP … (timed out after …)` | 1 — it produced no result, which is the `NOT RUN` contract above |
| a `pubspec.lock` that does not resolve | `✘ FAIL Dependencies` | 1 |

A green run that quietly checked nothing is the failure this rule exists to
prevent, which is also why excluding every suite by flag is exit 2 rather than
a green table with no rows, and why `carina test integration --skip-android
--skip-ios` — a leaf command with nothing left to run — is exit 2 as well.
A suite whose every platform was skipped is a skip at suite level, never a
pass: that run proved nothing about the platforms it did not touch.

### Timeouts

One suite's child is killed, with its whole process tree, after
**45 minutes**. The native suite takes **90**, because fablum's passes in
27m 46s with Gradle cache reuse and the clean rebuild is longer by an untimed
amount. Neither is configurable in `carina.yaml` today: the knob is the
`SuiteRunner` constructor, and the one suite with a measurement that needs a
different number already passes its own. A killed suite reports
`‣ SKIP … (timed out after 45m 0s …)` and exits 1, and its partial log is in
the run directory.

## Exit codes

| Code | Means |
|---|---|
| 0 | everything asked for ran and passed, or every suite was skipped on purpose |
| 1 | a suite failed, or one that was asked for could not run |
| 2 | the invocation is wrong — every suite excluded, both platforms skipped at a leaf command, no `carina.yaml` under `--root`, one that does not parse, or contradictory device flags |
| 64 | an unknown flag: `UsageException`, printed with the usage |
| 130 | interrupted. Every live child and its descendants are signalled deepest first, and no summary is printed |

130 is the POSIX `128 + SIGINT` rather than the `2` fablum's runners exit
with: `2` already means "misconfigured" in carina's CLI and in `./validate`.
It is true of all four subcommands — `unit`, `native`, `integration` and
`all` each own the children they spawn, so a Ctrl-C reaches `flutter test`,
Gradle, `xcodebuild` and whatever those started.

## Where the output goes

```
test_logs/
  all_tests/run_<yyyymmdd_hhmmss>_<pid>/
    summary.log              the orchestrator's own lines, ending in the verdict
    unit.log                 flutter test
    android.log              the Gradle task
    ios_build.log            flutter build ios --simulator
    ios_test.log             xcodebuild test
    android_summary.log      one per platform branch, in both modes
    ios_summary.log
    android_<device>_phase1.log   one per integration device, per phase
    ios_<device>_phase1.log
```

The pid in the directory name is not decoration: two runs starting in the same
second would otherwise write into one directory and overwrite each other's
logs.

The terminal gets less than the files do. The unit suite drops the app's own
log lines ([`tests.noise`](../04-development/cli.md#tests)), the native suite
keeps only build and test verdicts, and `--verbose` turns both filters off.
Every byte is in the log file either way.

The last line of a run is its verdict — `ALL RUN SUITES PASSED: …` or
`SUITES FAILED: …` — and it is load-bearing. `./validate` strips ANSI, drops
every line with no word character, keeps the last one left and cuts it at 120
columns, so that line is the only evidence a ledger row carries.

## The rows an app should carry

```
phase-exit	suites	carina test all --skip-integration --no-rerun
finalize	all	carina test all --parallel
```

`phase-exit` skips the device suite and reuses Gradle's build cache, which is
what makes the row affordable on every phase. `finalize` runs everything,
including the clean Android rebuild that is the only mode guaranteeing the
tests actually executed, with both device-bound suites branching their
platforms concurrently.

That clean runs **once, before either native branch starts** — not as part of
the Android task. `./gradlew clean` deletes `<app>/build`, and the iOS branch
builds into the same directory, so inside a branch it raced its sibling in
both directions under `--parallel`. It is skipped entirely when `--skip-android`
or `--no-rerun` leaves nothing for it to clean, and a clean that fails stops
the run before either branch starts rather than letting a `--rerun` claim a
recompile it did not get.

`validate` and `validators.conf` are human-owned: carina never writes a row
into an app's config, and `carina doctor` does not check for one. Adding
these two rows is the app's call, and the stage contract they run under is
the agent skills' `_shared/validators.md`.
