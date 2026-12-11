# carina_cli example

Install the command, scaffold an app, and run it:

```sh
dart pub global activate carina_cli
carina new garden_log --org dev.example --item plant --store
cd garden_log
flutter run
```

The app's identity lives in one file at its root. This is a trimmed copy of
the `carina.yaml` in carina's own reference app:

```yaml
app:
  name: carina_example
  version: 0.1.0+1
  display_name: Carina Garden
  bundle_id: dev.madbunnies.carinaexample
  application_id: dev.madbunnies.carina_example
  channel_prefix: dev.madbunnies.carina_example
  user_agent: "Carina Garden/0.1.0"

platforms:
  - ios
  - android

subsystems:
  collection: true
  l10n: true
  items: true
```

After editing it:

```sh
carina sync       # writes the identity into pubspec.yaml and the native projects
carina generate   # rewrites lib/carina.g.dart
carina doctor     # reports anything that still disagrees, and changes nothing
```

The checks an app's `validators.conf` usually runs:

```sh
carina check static                              # format, then analyze
carina test all --skip-integration --no-rerun    # unit and native suites
```

Every field and every doctor check is listed in
[`docs/04-development/cli.md`](https://github.com/mulev/carina/blob/main/docs/04-development/cli.md).
