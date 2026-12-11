# Store assets

A store listing needs the same screens photographed in every language it is
listed in. Doing that by hand is a day's work per release and wrong by the
next one, so carina ships the rig that does it: one command drives the app on
a device, puts each screen into a state the app describes, and photographs the
device once per locale.

```sh
carina shots --locales en,de,fr
```

Carina ships **no app identity and no store content**. The shot list, the
scenes, the fixtures and the locale set are the app's declaration. Carina owns
the mechanism that drives them.

## The three pieces

| Piece | Where | Why there |
|---|---|---|
| Scene contract, capture loop, locale sweep, guards, device handshake | `carina_shots` | needs a `WidgetTester`, so it needs `flutter_test` |
| Host poll loop, screenshot command | `carina_shots`, in `host.dart` | the driver process imports it; it is pure Dart inside a Flutter package, and the driver compiles for the plain VM |
| Device scan, status bar, staging, drive, delivery | `carina_cli` | no widgets; runs from `dart` with no project dependency |

The capture has to run inside a Flutter integration test: the screens are real
widgets driven through a `WidgetTester`, and nothing outside a `flutter_test`
binding can tap a card, open a sheet or wait for an image to decode. That
rules out `carina_cli`, which is pure Dart so `dart pub global activate` never
resolves the Flutter SDK. It also rules out `carina` itself: putting the
harness there would put `flutter_test` in the production dependency graph of
every app that depends on carina, and Dart has no conditional dependencies.

So the harness is its own package. An app adds it where it belongs:

```yaml
dev_dependencies:
  carina_shots: ^0.1.0
  flutter_driver:
    sdk: flutter
  integration_test:
    sdk: flutter
```

`carina new --integration-tests` writes all three, plus the two entrypoints
below and a starter contract.

**`carina_shots` is a `dev_dependency`, never a `dependency`.** Under
`dependencies` it ships `flutter_test` to users.

## What the app declares in `carina.yaml`

The hardware a capture runs on, and the two paths carina would otherwise have
to guess, live in the app's own config:

```yaml
shots:
  profiles:
    iphone: {platform: ios, match: iPhone}
    ipad: {platform: ios, match: iPad}
    android: {platform: android, match: android}
  # Both optional; the defaults are carina's own convention.
  seed_entrypoint: integration_test/store_assets_seed_test.dart
  fixture_dir: carina_shot_fixtures
```

- **`profiles`** is the app's answer to "which devices does this app's listing
  show". `platform` picks the family out of `flutter devices --machine`;
  `match` is a case-insensitive substring of a device's name, id or platform.
  Carina ships no device list, so an app that declares none is refused before
  any device is touched.
- **`seed_entrypoint`** is the test `--seed-test` runs instead of capturing.
- **`fixture_dir`** is the directory inside the installed app's documents
  directory that the contract and the fixtures are staged into. The app reads
  the same name back on the device — `shotFixtureRoot()` from `carina_shots`,
  or its own helper when it names its own directory here.

This is deliberately not in the contract: the contract is the file a website
or a listing pipeline mirrors, and it says which shots exist, not what
hardware a profile key runs on.

## The shot contract

One file, `integration_test/store_assets/shots.json`, says what this app
photographs and on what.

```jsonc
{
  "shots": {
    "S01": {"slug": "collection-grid", "state": "Collection grid, counter visible",
            "devices": ["iphone", "ipad", "android"], "theme": "light"},
    "S13": {"slug": "viewer-spread",   "state": "Double-page spread",
            "devices": ["ipad"], "theme": "light", "optional": true}
  }
}
```

- **`shots`** is every screenshot, keyed by the id a scene registers under.
  `slug` is the name a listing refers to it by, `state` is what the screen
  shows, `devices` are the profile keys it is captured on.
- **`optional: true`** keeps a shot out of the delivery gate. It is captured
  like any other; it just does not fail the run when it is absent.

A shot naming a profile the app does not declare is captured by nothing: no
run has that key, so the shot is never expected and never delivered.

## The fixture the app stages

Store screens need content, and content a store sees has to be content the app
is allowed to show. The app puts whatever its screens need —
a demo collection, a canned catalog response — in
`integration_test/store_assets/fixtures/`, and `carina shots` copies that
directory into the installed app's documents directory before the drive.

Nothing is bundled: the fixtures are not assets, `pubspec.yaml` lists none of
them, and no release build carries them.

**The rights rule:** nothing enters a fixture directory without a
public-domain or explicitly licensed origin recorded beside it. A screenshot
is published material. A cover image with no provenance is a takedown waiting
for a release.

An app whose screens need no staged data stages none — the contract still
arrives, because the harness reads it from the same directory.

## The capture harness

`runShotCapture` walks every locale, then every scene, in contract order. Six
seams are the app's:

| Seam | What it does |
|---|---|
| `pumpApp` | puts the app on screen — `CarinaApp(config: appConfig)` for a carina app |
| `beforeRun` | leaves the app in the state every shot starts from, once |
| `beforeEachLocale` | anything that has to be redone per language |
| `resetBetweenShots` | puts the content back the way each scene expects it |
| `applyLocale` | switches the app's language — `LocaleNotifier.instance.setLocale` |
| `report` | hands the run's summary to the binding the app owns |

A scene is an `arrange` and a `restore`. `arrange` is called with the app's
root screen showing and nothing open, and returns once the screen is final.
Routes it leaves open are popped by the harness, so a scene that only pushed
routes restores nothing.

```dart
final List<ShotScene<void>> appShotScenes = [
  ShotScene<void>(
    id: 'S01',
    arrange: (tester, fixture) async {
      await tester.tap(find.byType(ItemCard).first);
      await tester.pumpAndSettle();
    },
    restore: (tester) async {},
  ),
];
```

The two entrypoints `carina new --integration-tests` writes:

- `integration_test/store_assets_test.dart` — registers the scenes and calls
  `runShotCapture`.
- `test_driver/store_assets_driver.dart` — connects `FlutterDriver` and calls
  `serveShotCaptures`.

Neither is reachable from `main()`, which is why all three dev dependencies
stay out of a release build.

**Two libraries, and the driver takes the narrow one.**
`package:carina_shots/carina_shots.dart` is the whole package, harness
included, and the harness imports `flutter_test`. The driver is a host
program: `flutter drive` compiles it for the plain Dart VM, where no part of
Flutter's engine exists, and a `flutter_test` in that graph crashes the front
end inside the FFI transformer rather than reporting a missing import. So the
driver imports `package:carina_shots/host.dart`, which carries the host half
and nothing else. `carina_shots`' own suite compiles it for the VM on every
run, because that crash names neither the file nor the package.

## Why the host takes the picture

The harness does not screenshot the Flutter layer. It holds the finished
screen still and lets the host photograph the whole device, with
`xcrun simctl io … screenshot` or `adb exec-out screencap`.

Two reasons, both learned the hard way:

- A native platform view — a map, a video surface, a web view — is not drawn
  by Flutter, so a Flutter-layer screenshot leaves a hole where it was.
- `integration_test`'s own `onScreenshot` hook runs after every test, not at
  an arbitrary moment inside one, and on Android it replaces the live surface
  with a still image to take the picture.

So the device and the host take turns: the app registers two service
extensions, parks a locale and a shot id on the first, and waits. The driver
polls, photographs, and answers on the second. A capture the host never
answers fails the run after sixty seconds, naming the command to re-run it.

## What the harness does before every shot

Three waits, all carina's, none a scene's business:

- **Images.** `Image` builds a `RawImage` whose pixels stay null until the
  bytes are decoded. The harness waits for every one of them, so a screen
  photographs with artwork instead of empty boxes.
- **Keyboard.** `dismissKeyboardForShot` drops focus, waits for the view
  insets to clear, and then waits out the platform's own slide-out animation —
  Android 15 keeps drawing the IME for about 700 ms after the insets reach
  zero, measured on a Redmi A5.
- **Guards.** `ShotGuards.noVisiblePrice()` fails the capture when any visible
  text looks like a price: Unicode's `Sc` class, plus the markets that print a
  word. `ShotGuards.noVisibleText([...])` fails on the app's own banned list —
  a third-party source's name, a test account, a build tag.

A guard throws. It never passes quietly: a capture step that silently skips is
a lie the delivered PNGs cannot catch.

## Running a capture

```sh
carina shots --locales en,de,fr
```

| Option | Default | What it decides |
|---|---|---|
| `--locales <list>` | — (required, except under `--seed-test`) | Output locale codes, comma-separated, or `all` |
| `--shots <list>` | every shot the contract lists | Capture only these ids; an optional shot named here is back under the gate |
| `--profile <key>` | every declared profile | Capture only this profile; repeatable |
| `--device <key=id>` | the scan | Pin a profile to a device; repeatable |
| `--out <dir>` | `build/store_assets` | Where the assets are delivered, relative to `--root` |
| `--contract <path>` | `integration_test/store_assets/shots.json` | The shot contract |
| `--fixtures <path>` | `integration_test/store_assets/fixtures` | The directory staged onto the device |
| `--flavor <name>` | the app's own `prod`, when it declares flavors | The product flavor the install and the drive build |
| `--parallel` | off | Capture the resolved platforms concurrently, one branch per platform; profiles that share a platform still run one after another |
| `--seed-test` | off | Stage the fixtures, then run the app's `shots.seed_entrypoint` on each resolved device instead of capturing; writes no PNG |

**The flavor is read off the app, not configured.** A flavored app has no
flavorless variant — Gradle emits no task once a `productFlavor` exists, and
Xcode resolves a flavor through a scheme of that name — so the install and
the drive both have to name one. `carina shots` reads what
`android/app/build.gradle.kts` and the Xcode project declare: nothing for a
flavorless app, and `prod` for an app carina generated, because a store
screenshot shows the build the store gets. An app whose flavors are named
something else is told to name one with `--flavor` rather than guessed at.

Per profile: resolve the device, reset the app, build and install it, stage
the fixtures, freeze the status bar at 9:41 with full battery and signal, run
`flutter drive`, copy the PNGs and gate on what the contract expected. The
build is not optional: `flutter install` resolves a binary and never produces
one, and the install is what creates the data directory the fixtures are
staged into. The status-bar restore runs from a `finally`, and from a SIGINT
or SIGTERM handler as well, so neither a failed drive nor a Ctrl-C leaves a
device frozen — an interrupted run clears every device it had overridden and
exits 130.

**The PNGs are delivered even when the drive fails.** Everything under the
build root is deleted before a profile starts, so every file left in it is
that run's; a drive that died after four of five shots still copies the four,
and the run still fails. The delivered tree is the only artifact a store
listing import ever reads.

Every run opens a log directory under `<app>/test_logs/shots/`, printed as
`Logs: …` on the first line, and each profile's transcript is kept there as
`<profile>_summary.log` whether or not it was printed as it ran.

The delivered tree carries the app's version from `carina.yaml`, so two runs
of two versions coexist:

```
build/store_assets/1.2.0/de/iphone/S01.png
```

A `+build` suffix is dropped: `version: 1.2.0+3` delivers under `1.2.0/`,
because the build number is the store's, not the listing's.

**Profiles run one after another by default, and `--parallel` forks one
branch per platform — never per profile.** `iphone` and `ipad` build the same
Xcode target into `build/ios/Debug-iphonesimulator` with different
`--dart-define`s, so running them at once either corrupts the build or hands
one simulator the other profile's binary. Inside a branch the profiles stay
sequential. Under `--parallel` nothing is printed until every branch has
finished, and the transcripts are then replayed in the contract's own profile
order, so the output reads the same whichever device was faster.

**`--seed-test` writes a fixture rather than shipping one.** It stages the
fixtures and runs the app's own `shots.seed_entrypoint` on each resolved
device:
no status-bar override, no `flutter drive`, no PNG. The seed test asserts
that what was staged is what the scenes expect, which is the check a capture
cannot make for you. `--locales` is not required for it, and a profile the
contract has no shot for is not an error there.

**A real device or simulator is the subject.** `carina shots` boots nothing
itself — attach a device or boot a simulator first. A physical iOS device is
refused: `simctl status_bar` exists for simulators only, so its status bar
cannot be overridden and its screenshots would not match the rest.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `No shot fixtures are staged` | the entrypoint was run by hand | run it through `carina shots`, which stages them |
| `declares no shot profile` | `carina.yaml` has no `shots.profiles` block | add it; carina ships no device list |
| a shot nothing captures | a typo in a shot's `devices` | fix the key, or declare the profile in `shots.profiles` |
| `no device matching "iPad" on ios` | nothing is booted for that profile | boot it, or pass `--device ipad=<id>` |
| `2 devices match "iPhone"` | two simulators are up | pick one at the prompt; with no terminal to ask on, pass `--device iphone=<id>` |
| `is a physical iOS device` | an iPhone is plugged in | use a simulator |
| `the capture left no report` | the drive died before the loop finished | read the drive's own output above it |
| `MISSING en iphone S02` | no scene is registered for that shot, or its capture failed | register the scene, or read the drive output for the failure |
| `No host capture of … within 60s` | the driver is not running or not answering | run through `carina shots`, which starts it |
| a device still shows 9:41 | the run was killed with SIGKILL, or the machine went down mid-capture — SIGINT and SIGTERM restore on their way out | `xcrun simctl status_bar <id> clear`, or `adb shell am broadcast -a com.android.systemui.demo -e command exit` |

## Cost and upkeep

A full sweep is the whole shot list times every locale on every profile, one
screen at a time. Budget minutes per locale, hours for a large listing, and
run it per release rather than per commit — this is why `--locales` is
required rather than defaulted to everything. `--parallel` buys back the
wall-clock difference between the platforms; two profiles on one platform
stay sequential, so a listing with an iPhone and an iPad profile is no
faster for it.

The capture itself has no validator row: it needs a booted device and takes
minutes to hours, so it is run by hand per release. `carina_shots`'s own suite
and `carina shots`'s own suite run without any device at all, and they are
what a change to this rig is checked against.
