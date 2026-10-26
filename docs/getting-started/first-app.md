# Your first app

One command writes a runnable app. The whole point of the flags below is that
you answer the questions once, at generation time, and never wire a subsystem
you did not ask for.

```sh
carina new garden_log \
  --org dev.example \
  --display-name "Garden Log" \
  --item plant --item-plural plants \
  --platforms ios,android \
  --store --viewer --integration-tests
cd garden_log
./validate run phase-exit
```

That second command is the part worth pausing on: a freshly generated app
passes its own format, analyze and test rows. If it does not, that is a bug in
carina, not an exercise left for you.

## Picking the flags

**`--item` is the one that matters most.** Carina ships no item type and no
noun for one. `--item plant` names the app's model `Plant`, its file
`lib/plant.dart` and its screen `PlantCollectionScreen`. Pick the word your
domain actually uses. `--item-plural` is only needed when adding an `s` would
be wrong (`--item shelf --item-plural shelves`).

**`--org` decides two identifiers you cannot easily change later**: the iOS
bundle id and the Android application id. Use your real reverse-DNS prefix even
for a throwaway.

**The subsystem flags are additive and all default off.** `--store` persists
the collection in SQLite, `--monetization` wires the purchase plumbing and a
paywall, `--guidance` adds the teaching engine, `--catalog` a remote-catalog
screen over OPDS, `--viewer` the chrome around one open item, and
`--debug-overlay` the shake-to-open debug panel. `--all` turns on the lot,
which is useful for looking around and wasteful for shipping.

**`--integration-tests` is separate from `--all`** because it costs you a
device-bound suite. Take it if you intend to run one.

The exhaustive option table, including the two licences the generator ships and
what `--carina-path` is for, is in
[`04-development/new.md`](../04-development/new.md).

## What you get

```
garden_log/
  carina.yaml              the app's identity, and the only place it is written
  pubspec.yaml             carina plus whatever the chosen subsystems need
  lib/
    main.dart              one runCarina() call and the config it passes
    plant.dart             your item model, implementing carina's contract
    collection_screen.dart the first screen, built on carina's grid
    plant_store.dart       (--store) the SQLite store and its row codec
    l10n/app_en.arb        the app's own strings
  test/                    a widget test that already passes
  integration_test/        (--integration-tests) the device-bound suite
  android/ ios/            real platform projects, from `flutter create`
  validate validators.conf the repo's own check runner
  scripts/                 test and build-number helpers
```

Three steps produced that: `flutter create` for the platform folders Flutter
owns and keeps current, the `carina_app` brick rendered over the top, and a
toolchain pass that syncs identity, resolves and formats. The order is why the
brick overwrites: Flutter's counter app is scaffolding, not a starting point.

## The three files you edit first

1. **`lib/<item>.dart`** — replace the placeholder fields with your domain's.
   Carina reads seven members off your model; everything else on it is yours
   and invisible to the framework.
2. **`lib/collection_screen.dart`** — the long-press menu is a list you write.
   The generator leaves a delete row; add yours.
3. **`carina.yaml`** — name, version, support email, and the icon and splash
   blocks once you have artwork. Then `carina sync`.

Everything else can wait.

## Next

[`carina.yaml`](carina-yaml.md) — what the identity file declares, and what
`carina sync` does with it.
