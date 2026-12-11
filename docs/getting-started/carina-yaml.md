# `carina.yaml`

Every carina app has one, at its root. It holds what belongs to the app —
name, ids, version, artwork, which subsystems are compiled in — and nothing
that belongs to the framework. Carina ships no app identity, so this is where
yours is declared, once, and `carina sync` copies it into the eight or so
places Xcode, Gradle, CMake and the web runner each want their own copy.

This page walks the five blocks. The exhaustive key-by-key table, including
every validation rule, is in
[`04-development/cli.md`](../04-development/cli.md#carinayaml).

## The reference app's own file

`example/carina.yaml` in this repo, verbatim:

```yaml
app:
  name: carina_example
  description: "Reference app for the carina framework: a garden, not a bookshelf."
  version: 0.1.0+1
  display_name: Carina Garden
  display_names: {}
  bundle_id: dev.madbunnies.carinaexample
  application_id: dev.madbunnies.carina_example
  channel_prefix: dev.madbunnies.carina_example
  user_agent: "Carina Garden/0.1.0"
  support_email: support@example.com
  homepage: https://github.com/mulev/carina
  organization: Madbunnies

platforms:
  - ios
  - android

icons: {}
splash: {}

subsystems:
  collection: true
  l10n: true
  items: true
  monetization: true
  guidance: true
  catalog: true
  opds: true
  viewer: true
  debug: true
```

## `app:`

Identity. `name` is the pub package name and has to match `pubspec.yaml`.
`version` is the single source for both the pubspec version and the native
build numbers, so bumping it here is the whole release bump.

The build number is optional, and leaving it out is the useful case. Declare
`1.2.0` and `carina sync` writes the semver while keeping whatever `+N` the
pubspec already carries, which is what a CI job or a pre-push hook bumps on
every build; `carina doctor` says nothing about that number either. Declare
`1.2.0+41` and carina owns both halves, overwriting anything on disk.

The two ids are separate on purpose and often differ: Apple rejects an
underscore in a bundle id, Android does not, and the generator strips the
underscore for `bundle_id` while leaving `application_id` alone. That is why
the example reads `dev.madbunnies.carinaexample` on one line and
`dev.madbunnies.carina_example` on the next. It looks like a typo. It is not.

`display_names` takes per-locale overrides of the launcher name and is almost
always `{}`. `previous_names` is the other optional one: list a name the app
used to ship under and `carina sync` will hunt for leftovers of it.

## `platforms:`

The targets this app ships. Sync writes identity only into the platforms listed
here, and reports a listed platform whose directory is missing rather than
quietly skipping it.

## `icons:` and `splash:`

These two blocks are handed straight to `flutter_launcher_icons` and
`flutter_native_splash`. A freshly generated app has no artwork, so both are
`{}` and running sync writes nothing for them. Fill them in once you have the
files — `new.md` lists the keys.

## `subsystems:`

A record of which facets the app compiles in. It is documentation and a doctor
input, not a switch: what actually decides whether `package:carina/viewer.dart`
ends up in your binary is whether any file under `lib/` imports it. The flag
buys you a smaller check than it once did — `carina doctor` no longer demands a
package per facet, because every facet is a seam whose implementation is yours
to pick, and an item store opened through `sqflite_common_ffi` is as correct as
one opened through `sqflite`. What it does check is the import: a package your
`lib/` reaches for and your `pubspec.yaml` does not declare is a finding, and
`l10n: true` additionally requires `flutter_localizations` and `intl`, which
your own gen-l10n output imports. See `../04-development/cli.md`.

That distinction is the framework's central bet, and it is measured rather than
asserted: `example/test/opt_in_cost_test.dart` builds the reference app twice,
once with every subsystem and once with none, and fails if a facet the second
build never registered contributes a single byte to its Dart snapshot.

## Changing it

Edit the file, then:

```sh
carina sync       # writes it into the native projects
carina generate   # refreshes lib/carina.g.dart
carina doctor     # reports anything still out of step
```

`carina sync --dry-run` exits 1 when something would change, which makes it a
usable CI gate for "did someone hand-edit the Xcode project again".
[`04-development/sync.md`](../04-development/sync.md) lists every key sync
writes and every file it writes it to.

## Next

[Running it](first-run.md) — getting the app onto a device, and swapping the
generated item type for your own.
