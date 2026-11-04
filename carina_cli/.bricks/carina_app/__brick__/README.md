# {{{display_name}}}

{{{description}}}

Built on [carina](https://github.com/mulev/carina), scaffolded with
`carina new`. Licensed under {{{licence}}} — see [LICENSE](LICENSE).

## Running it

```sh
flutter pub get
flutter run{{#integration_tests}} --flavor prod{{/integration_tests}}
```
{{#integration_tests}}
## Build flavors

Two, `prod` and `fixtures`, identical but for one thing: `pubspec.yaml` gates
`integration_test/fixtures/` on `fixtures`, so only that build carries the
integration-test data. `prod` is the build the store gets, and every command
here names one — Gradle emits no flavorless variant once a flavor exists.

```sh
flutter run --flavor prod                 # the app, as it ships
./scripts/run_integration_tests.sh        # names `fixtures` itself
```
{{/integration_tests}}

## Checking it

The repo validates itself. `validators.conf` says which command runs at which
stage, and `./validate` runs them and writes the result to `ledger`, which is
committed with the work it proves.

```sh
./validate run phase-exit     # format, analyze, the suites — before every commit
./validate verify phase-exit  # confirm the ledger matches the tree
./validate run finalize       # everything, once, before a release
```

`./scripts/run_all_tests.sh` is what the suites row calls; run it directly for
the full table. A suite that could not run — no device, no toolchain — fails;
only a skip you asked for passes.

## Where things live

| Path | What it is |
|---|---|
| `lib/main.dart` | The whole boot: identity, slots, the subsystems this app turned on |
| `lib/{{{item_noun}}}.dart` | The app's item — carina's seven-member contract plus your own fields |
| `lib/collection_screen.dart` | The first screen, over carina's collection grid |
| `lib/l10n/app_en.arb` | This app's strings. Carina's own are a separate set |
| `carina.yaml` | Identity, platforms and the subsystem list. Edit, then `carina sync` |
| `Makefile` | `make ios prod`, `make android prod`, `make build-number` |

## Changing the app's identity

`carina.yaml` is the single source of truth. Edit it, then:

```sh
carina sync       # writes the identity into every native project
carina generate   # refreshes lib/carina.g.dart
carina doctor     # reports anything still out of sync
```

## Artwork

A generated app ships none, so `carina.yaml`'s `icons:` and `splash:` blocks
are empty. Fill them in once you have the files — the keys are listed in
carina's `docs/04-development/new.md`.

## Crash reporting, and selling something

Carina links no vendor plugin, so neither comes with it. Add
`carina_firebase` to report crashes, performance, analytics or remote config
to Firebase. {{#monetization}}`carina_iap` is already declared, because this
app sells a lifetime unlock and `Monetization.fromConfig` needs a store:
replace `InAppPurchaseStore()` in `lib/main.dart` with your own
`PurchaseStore` if you sell somewhere it does not reach.{{/monetization}}{{^monetization}}Add
`carina_iap` to sell through the app stores.{{/monetization}} `carina doctor`
reports either one this app's code imports without declaring.
