# Device resolution

Every carina command that drives a device — `carina test`, `carina run`,
`carina shots` — answers the same question first: which device does this run
use? One module answers it, `packages/carina_cli/lib/src/devices/`, so the answer does
not drift between commands. `carina devices` prints that answer without
running anything.

## The scan

One scan per run:

```sh
flutter devices --machine --device-connection=attached
```

Three things are decided by that line.

**Attached only.** A wirelessly paired iPhone shows up in `flutter devices`
and takes minutes to install onto, when it does not simply time out. Fablum
filtered those out of the human table by grepping `(wireless)` out of it; the
machine payload carries no connection field at all, so carina does not ask for
them. Same outcome, one fewer round trip, and a wireless phone can no longer
slip in behind a name that does not say so.

**Machine readable.** The payload is JSON, so a device whose name contains a
bullet or a parenthesis cannot be mis-parsed into two columns.

**Once.** The device set is read at the start and reused for the rest of the
run. A second scan mid-run would let the set change under a suite that already
decided what it was running on. The one exception is an AVD carina itself
started: that device did not exist during the first scan, so the rule it
breaks never applied to it, and the scan is explicitly invalidated.

Desktop and web rows are dropped by a keep-list: `ios*` and `android*` are
kept, everything else — `darwin-*`, `linux-*`, `windows-*`, `web-javascript`,
`fuchsia-*`, `flutter-tester`, and whatever the SDK names next — falls
through. All three commands drive a mobile device, so a desktop row is noise
an auto-pick must never take.

A `flutter devices` that fails is an environment failure, not an empty device
list. The run stops and says so, rather than reporting "no device found" for a
machine whose Flutter install is broken.

## The three tiers

An unattended run takes candidates in this order:

| Tier | What it is | Where it comes from |
|---|---|---|
| `physical` | a phone or tablet on the cable | `emulator: false` in the payload |
| `running-virtual` | a booted simulator, or an emulator with a serial | listed, and `simctl` says `Booted` |
| `stopped-virtual` | a simulator that is shut down | listed, and `simctl` does not |

**Physical first is carina's decision, and it differs from fablum's.** Fablum
orders booted-simulator-first, because its pain was a cold boot in the middle
of a run. That ordering also means a connected phone loses to a simulator that
happens to be awake, which is the wrong default: a physical device is the
thing the app ships to, it exercises real GPU, storage, thermal and permission
behaviour, and a bug that only reproduces there is the expensive kind.

Within a tier the scan order is kept, unchanged from fablum. Only iOS
populates the stopped tier — a stopped AVD has no serial and never appears in
the scan at all.

**The preference never hides a device.** Every tier is listed in the prompt
and in `carina devices`. The ordering decides only what a run with nobody
watching takes.

Three escapes, and no others — the device flags below belong to the commands
that drive a device, so they arrive with `carina test` and `carina run`;
`carina devices` is the part of this page that ships today:

- **The caller named one.** `--device`, `--android-device` and `--ios-device`
  win outright and skip the ordering. An id nothing matches is an error, not a
  fallback to the auto-pick.
- **`--all-devices`** ignores the ordering entirely and runs every attached
  mobile device.
- **The work needs a virtual device.** Only `carina shots` does: `simctl
  status_bar` freezes the clock at 9:41 and has no physical equivalent, so
  shots refuses a physical iOS device for a profile. That refusal lives in
  `carina shots` alone.

## Booting

The pick is pure: it chooses and returns, and it boots nothing. Readying the
device it chose is the caller's next line, and it happens **before any build
starts**.

- **A shut-down simulator is booted** with `xcrun simctl bootstatus <id> -b`,
  which boots and waits in one call. An already-booted simulator is left
  alone — nothing is cold-booted twice. A physical device is not `simctl`'s to
  boot and passes straight through.
- **An AVD named by `--android-device`** is started with `emulator -avd
  <name>`, and carina then waits for the serial to appear in `adb devices`,
  for `adb wait-for-device`, and for `getprop sys.boot_completed` to answer
  `1`. Every wait is bounded; an AVD that never finishes booting fails the run
  rather than hanging it. Carina never shuts an emulator down afterwards.
- **A device that will not come up fails the run.** It is never a skip. A
  suite the environment refused did not do what was asked, which is the rule
  the whole test-runner epic rests on.

The order matters more than it looks. Measured in fablum on 2026-11-04: the
runner picked a shut-down simulator, spent 519 seconds on the Xcode build, and
`simctl install` then failed with CoreSimulator code 405, "Unable to lookup in
current state: Shutdown". The boot has to happen before the build, not after
it.

Simulators are left in the state the run found them in. One carina booted is
shut down again; one that was already up and that `xcodebuild` tore down on
its way out is re-booted.

## The prompt

With several candidates and a human present, carina lists them all and asks.
Each suite asks once, before it builds anything: `carina test native` for the
booted simulator XCTest runs on, before the Android branch starts, and
`carina test integration` for its targets. `carina test all` therefore asks at
the start of each of those two suites.

```
  Multiple devices found:
    1) Pixel 8 • 4A1B2C3D • physical
    2) sdk gphone64 arm64 • emulator-5554 • emulator (running)

  Select device [1-2]:
```

The list, the question and the answer all go through `/dev/tty`, not stdin,
stdout or stderr. A runner invoked from `./validate` has its stdin piped and
its output in the row's log, so a prompt written there would wait on a
question nobody can see. Only the pick itself (`Using …`) goes to stdout, for
the log.

Carina asks only when a human could answer. `/dev/tty` exists and is
world-readable even with no controlling terminal, so testing for readability
lies; the only honest probe is to open it. Fablum learned that by measurement:
without the probe, every read failed instantly and its retry loop spun —
2 GiB of log in 24 minutes.

Without a terminal, the first candidate in tier order is taken and the choice
is printed. An answer out of range re-asks; an EOF takes the first rather than
re-prompting forever.

## `carina devices`

```
$ carina devices
Carina devices — /Users/mulev/Documents/projects/fablum
  android — 2 attached
    → Pixel 8 • 4A1B2C3D • physical   taken: physical device
      sdk gphone64 arm64 • emulator-5554 • emulator (running)
  ios — 2 attached
    → iPhone 16 Pro • B1C2D3E4-… • simulator (booted)   taken: running virtual device
      iPhone 16 • A9B8C7D6-… • simulator (shut down)
  AVDs — start one with --android-device <name>: Pixel_7_API_35
```

One section per mobile platform `carina.yaml` declares, each in tier order,
with `→` marking the device an unattended run would take and naming the tier
that won it. The AVD line is separate from the scan on purpose: an AVD is
something to start, not something attached.

**It changes nothing.** No simulator is booted and no emulator is started —
a listing that boots a simulator is a listing nobody can run twice.

| Flag | What it does |
|---|---|
| `--platform <android\|ios>` | List one platform. Default: every mobile platform the app declares. |
| `--json` | Emit the listing as JSON and nothing else, for a CI step to read. |
| `--root <dir>` | The app to inspect. Global, like every other carina command. |

```json
{
  "android": {
    "taken": "4A1B2C3D",
    "devices": [
      {"id": "4A1B2C3D", "name": "Pixel 8", "targetPlatform": "android-arm64",
       "virtual": false, "running": true, "tier": "physical"},
      {"id": "emulator-5554", "name": "sdk gphone64 arm64",
       "targetPlatform": "android-arm64", "virtual": true, "running": true,
       "tier": "running-virtual"}
    ]
  },
  "ios": {"taken": "B1C2D3E4-…", "devices": []},
  "avds": ["Pixel_7_API_35"]
}
```

`taken` is null when the platform has no device.

| Exit | Means |
|---|---|
| `0` | every declared mobile platform has a device |
| `1` | the scan failed, or a declared platform has none |
| `2` | no `carina.yaml`, a schema error, or a platform the app does not declare |

A green `carina devices` must not disagree with the `carina test` that is
about to fail on the same tree, which is why a declared platform with no
device exits 1 rather than printing an empty section and calling it success.
