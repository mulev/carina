# Installing carina

Two things get installed: the Flutter SDK, which you probably already have, and
`carina_cli`, which is the only carina piece that lives outside your project.

## Flutter

Carina is built against one Flutter version, named in the `.fvmrc` at the root
of the carina repository, and needs the Dart constraint its `pubspec.yaml`
declares. Those are the versions `carina doctor` holds your app to. Check what
you have:

```sh
flutter --version
```

If the Flutter line is older, upgrade before going further — carina uses
language features that will not parse on an older SDK, and the error you get
says nothing useful about why.

```sh
flutter upgrade
```

You also need the toolchain for whatever you intend to build: Xcode for iOS and
macOS, Android Studio or a standalone JDK plus the Android SDK for Android.
`flutter doctor` is the usual arbiter of whether those are in order, and carina
has no opinion beyond what it says.

## The command line

```sh
dart pub global activate carina_cli
```

`carina_cli` is pure Dart. Activating it resolves five small packages and no
Flutter SDK, which is why it installs in a couple of seconds and works the same
on a CI runner that has never seen a Flutter checkout.

If your shell cannot find `carina` afterwards, the pub cache's `bin` is not on
your `PATH`. Add it:

```sh
export PATH="$PATH":"$HOME/.pub-cache/bin"
```

## Checking it worked

```sh
carina --help
```

That lists five subcommands: `doctor`, `generate`, `new`, `shots` and `sync`.

Inside an existing carina app, the real check is:

```sh
carina doctor
```

which reports every place the project disagrees with its own `carina.yaml`. In
a fresh checkout that should be silent. See
[`04-development/cli.md`](../04-development/cli.md) for the full list of checks
and what each one means.

## The library

You do not install carina itself. `carina new` writes the dependency into the
app it generates, and that is the only place it needs to be:

```yaml
dependencies:
  carina: ^0.1.0
```

Adding it by hand to an existing app works too (`flutter pub add carina`), but
you will be doing the wiring `carina new` would have done for you. Start with
the generator; port the pieces you need into an existing app afterwards.

## Next

[Your first app](first-app.md) — `carina new`, flag by flag.
