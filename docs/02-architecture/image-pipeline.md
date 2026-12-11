# The image pipeline

```dart
import 'package:carina/images.dart';
```

Bytes in, bounded bitmaps out. Seven entry points, all of them about one
question: how much memory an image costs between arriving and being painted.

| Entry point | What it is |
|---|---|
| `jpegImageBytes` | Re-encodes raster bytes as JPEG, capped at a height |
| `saveImageBytes` / `timestampedImageStem` / `defaultImageDirName` | The on-disk layout of a stored image |
| `isAboveSizeFloor` / `imageSizeFloor` | Tells artwork from a feed's row icon, by header |
| `RemoteImageCache` | Fetched bytes kept on disk between launches |
| `RemoteImage` | An `ImageProvider` reading out of that cache |
| `ImageColorCache` | The dominant colour of an image file, cached by path |
| `imageDecodePixels` | The ceiling an image should decode at |

## The memory contract

The donor app's 3.1.0 release notes state the problem in the terms a user
sees: an image drawn for a printed page costs 22 MB of memory to fill a
thumbnail a couple of centimetres tall, and a shelf of five of those was enough
to push the app over the line on a 3 GB phone. After the fix, measured on the
reported device, a shelf of five printed-size images went from **338 MB in use
at startup to 224 MB** — against **230 MB for an empty library**. The images
stopped being the thing that decided whether the app survived.

It takes two halves, and neither works alone.

### Write side — JPEG, then the cap

`saveImageBytes` sends everything through `jpegImageBytes` before it writes.

```dart
final relativePath = await saveImageBytes(
  bytes: downloaded,
  appDocumentsPath: docs.path,
  stem: timestampedImageStem(item.id),
);
```

The conversion is not cosmetic, and the cap is not the whole fix. A PNG has to
be unpacked **whole** before it can be shrunk, so a height limit buys nothing
for one: the peak allocation has already happened by the time the limit
applies. A JPEG is unpacked small to begin with, because the decoder can scale
while it reads. So the two travel together — convert, then cap at 2048 px —
and a `.jpg` extension on disk is accurate rather than aspirational.

Bytes that are already JPEG, and bytes no decoder recognises, are written
exactly as received; `jpegImageBytes` answers `null` for both, which callers
read as *keep the original*.

Three branches inside it are load-bearing, each with its own case in
`test/images/jpeg_image_bytes_test.dart`:

- a palette or low-channel source is converted first — a 1-channel pixel
  answers 0 for green and blue, so a grayscale image would encode dark red;
- an alpha channel is flattened onto white — JPEG has none, and a transparent
  pixel's RGB is 0, so the transparent regions would encode black;
- the downscale averages rather than point-samples, which `copyResize` silently
  refuses to do for an un-de-palettised image.

`saveImageBytes` calls no plugin and takes the documents path as a string, so a
caller on a `compute` isolate — which has no platform channel — reaches it.

### Draw side — a ceiling, from a constant

`imageDecodePixels` turns a logical extent and the device pixel ratio into the
number a caller hands `ResizeImage` or `cacheHeight`:

```dart
Image(
  image: ResizeImage(FileImage(file), height: imageDecodePixels(context, 166)),
  fit: BoxFit.cover,
)
```

**Pass a constant extent, never one read off a laid-out box.** This is the rule
the function exists to carry, and getting it wrong is worse than not having the
function. Flutter's image cache keys a `ResizeImage` entry on the target size,
so a ceiling derived from a laid-out width changes on every reflow — a
rotation, a rail opening, a pane opening — and each new value keys a fresh
entry. The image already in memory is decoded again, and both bitmaps stay
resident. Pass the widest box the layout can produce and over-decode the narrow
case; that costs a fraction of one extra decode.

The floor of 1 keeps a degenerate zero-extent layout away from `ResizeImage`'s
`height > 0` assertion.

`test/images/image_pipeline_integration_test.dart` asserts both halves at once:
a 1600×2400 source stored through `saveImageBytes` and drawn into a 166 pt box
at `devicePixelRatio: 3` arrives in memory 498 px tall and 332 px wide — not
2400, the source's height, and not 2048, the stored artefact's.

## The read path

```
RemoteImageCache.bytesFor(url) → RemoteImage(url, cache: …) → ResizeImage(…)
```

`RemoteImageCache` keeps fetched bytes in the OS cache directory, keyed by a
sha1 of the URL, and deletes the least recently read entries once the directory
passes `maxBytes` (20 MB by default). Four behaviours in it each fixed a
defect, and each has a case in `test/images/remote_image_cache_test.dart`:

- concurrent calls for one URL share a single fetch — twenty tiles asking at
  once is the normal case for a grid;
- a `data:` URL is answered from its own bytes, with no request and nothing
  written, and is refused outright when it is only a row icon
  (`isAboveSizeFloor`);
- a read that fails — an evicted file, an unparseable href, a dead transport —
  answers `null` rather than throwing, because one unavailable image must never
  abort the import or scroll that asked for it;
- an entry is touched to the *next* whole second on read, because
  `setLastModified` truncates to seconds while a write records milliseconds,
  and stamping `now` inverts the eviction order exactly where it is busiest.

Carina ships **no app-wide instance** of it. The cache is constructed and
passed:

```dart
final cache = RemoteImageCache();            // or with your own http.Client
Image(image: RemoteImage(url, cache: cache));
```

`RemoteImage` replaces `NetworkImage` wherever an app draws a remote image. The
difference that matters is not the fetch — it is that these bytes outlive the
process, so an image survives a relaunch as well as a scroll. Its `==` and
`hashCode` are keyed on the URL alone: Flutter's image cache keys on the
provider object, so letting the cache instance into equality would let a test
double silently split the key.

The fetch itself enters as an `http.Client`. Carina ships no retry policy and
no user-agent; an app that wants either supplies a wrapping client.

## `ImageColorCache`

One instance per owner, not one per app:

```dart
final colors = ImageColorCache();
final accent = await colors.extract(item.coverPath);
```

It answers `null` for an empty path, an absent file, or a failed extraction,
and a failure is not cached, so a later call tries again. There is no `clear()`
— a fresh `ImageColorCache()` is the reset, which is what a test uses.

## The one static that survived

`RemoteImage.debugDecodeCount` and `debugResetDecodeCount()` are
`@visibleForTesting` instrumentation, and they are the only static mutable in
the facet. The counter is the only honest way to observe that resolving one URL
repeatedly costs one decode — which is half of the property this facet exists
to protect. Every other static in the donor set went: the cache's app-wide
instance and its test override, and the whole of the colour cache, which was a
static map with a `clear()` its suite called in `setUp`.

## Dependencies

Five, all permissive, none copyleft.

| Package | Constraint | Licence | Needed by |
|---|---|---|---|
| `image` | `^4.5.4` | MIT | `jpegImageBytes`, the test fixtures |
| `crypto` | `^3.0.3` | BSD-3-Clause, Dart project authors | sha1 file names in `RemoteImageCache` |
| `http` | `^1.6.0` | BSD-3-Clause, Dart project authors | the fetch seam, and `package:http/testing.dart` in the suites |
| `path_provider` | `^2.1.1` | BSD-3-Clause, The Flutter Authors | the OS cache directory |
| `path` | `^1.8.3` | BSD-3-Clause, Dart project authors | path joins in the store and the cache |

## Why `covers` is the default directory name

`defaultImageDirName` is `'covers'`. The symbol is generic because the facet
is: nothing here knows what an item is. The *value* is the layout both donor
apps already wrote to disk, and a store that resolves a recorded relative path
has to keep reading the directory it wrote. An app with another layout passes
`directory:` to `saveImageBytes`.
