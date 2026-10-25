# Utils

Six standalone functions and classes behind one import. Nothing here knows
what your app is about: no file formats, no product tiers, no domain nouns.

```dart
import 'package:carina/utils.dart';
```

| Entry point | What it does |
|---|---|
| `CarinaLogger` | Logs to the console and offers warnings and errors to a sink |
| `CarinaLogSink` / `CarinaLogLevel` / `NoOpCarinaLogSink` | The seam a crash reporter plugs into |
| `redactSecrets` | Strips the value of every sensitive URL parameter from a string |
| `StringSimilarity` / `StringSimilarityConfig` | Scores how closely two title/subtitle pairs describe the same thing |
| `resolveLocale` | Picks the closest supported locale, falling back to English |
| `FallbackMaterialLocalizationsDelegate` / `FallbackCupertinoLocalizationsDelegate` | Flutter's own widget strings for Luxembourgish and Maltese |

## Logging

Four levels, one funnel:

```dart
CarinaLogger.debug('parsed in 12ms');
CarinaLogger.info('store opened', channel: 'Collection');
CarinaLogger.warning('disk almost full', error: statfsError);
CarinaLogger.error('write failed', error: e, stackTrace: s);
```

Every message passes through `redactSecrets` before it goes anywhere, so a
request URL can be logged as-is and no call site has to remember to sanitize
one. The same applies to the `error` object: if its `toString()` carries a
secret, the redacted text replaces it.

`channel` is the only grouping carina offers, and it is the app's word, not
carina's. `CarinaLogger.info('store opened', channel: 'Collection')` prints
`[Collection] store opened`. Carina ships no channel constants — a framework
that shipped `CarinaLogger.epub()` would be a framework that knows what an
EPUB is.

In tests, `CarinaLogger.enableTestMode()` silences console output and sink
forwarding alike; `disableTestMode()` restores both.

## The sink seam

`CarinaLogger` never names a crash reporter. It hands every warning and error
to whatever implements `CarinaLogSink`:

```dart
abstract interface class CarinaLogSink {
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  });
}
```

Registration is one line, usually at bootstrap:

```dart
CarinaLogger.sink = const CrashReporterLogSink();
```

The default is `const NoOpCarinaLogSink()`, so an app that registers nothing
pays one virtual call per warning or error and nothing else.

Three contract rules, each of them load-bearing:

- **`write` must not throw.** `CarinaLogger` catches anyway — logging is where
  errors end, not where they start — but a sink that throws has silently
  dropped a record.
- **`write` returns `void`.** Every log call site in carina is synchronous. A
  sink whose backend is async owns the fire-and-forget and its error handling.
- **Only `warning` and `error` cross the seam**, and only outside debug and
  test mode. A warning arrives with its reason already composed:
  `[WARNING] disk almost full — No space left on device`.

What a level is worth is the sink's decision. Carina's observability facet
implements it over a crash reporter:

```dart
class CrashReporterLogSink implements CarinaLogSink {
  const CrashReporterLogSink();

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final reporter = Observability.crashReporter;
    if (!reporter.isEnabled) return;
    switch (level) {
      case CarinaLogLevel.error:
        unawaited(
          reporter
              .recordError(
                error ?? message,
                stackTrace ?? StackTrace.current,
                fatal: false,
              )
              .catchError((_) {}),
        );
      case CarinaLogLevel.warning:
        reporter.log(message);
      case CarinaLogLevel.debug:
      case CarinaLogLevel.info:
        break;
    }
  }
}
```

Note what the logger does *not* do: it passes the call site's `stackTrace`
through unchanged, including when that is null. Substituting
`StackTrace.current` is the sink's job, because only the sink knows whether
its backend needs one.

## Locales

`resolveLocale` matches language *and* country first, so `pt_BR` reaches the
Brazilian strings rather than the European ones, then language alone, so
`de_AT` still reads German, then returns `Locale('en')`. It returns a locale
in every case — never null — which is what keeps `MaterialApp` building.

The two fallback delegates fix a crash, not a cosmetic gap.
`GlobalMaterialLocalizations` covers the 82 languages in
`kMaterialSupportedLanguages`; Luxembourgish (`lb`) and Maltese (`mt`) are not
among them. An app that lists either in `supportedLocales` and supplies no
delegate for it throws on the **first** `MaterialApp` build — *"A
MaterialLocalizations delegate that supports the lb locale was not found"* —
so the app never opens at all for anyone whose phone is set to either
language. Your own ARB files being complete does not help: what is missing is
the framework's own furniture, the date picker's month names and the text
selection menu.

```dart
MaterialApp(
  localeResolutionCallback: resolveLocale,
  localizationsDelegates: const [
    FallbackMaterialLocalizationsDelegate(),
    FallbackCupertinoLocalizationsDelegate(),
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: const [Locale('en'), Locale('lb'), Locale('mt')],
);
```

Luxembourgish borrows German, which Luxembourg uses as a written language.
Maltese borrows British English rather than plain English: these delegates
carry date order, and plain `en` means `en_US`, which would show Malta
`mm/dd/yyyy` and read a typed 03/10/2026 as 10 March.

Both delegates answer `isSupported` only for those two languages and yield
everything else to `GlobalMaterialLocalizations`. A locale outside the map
degrades to the pre-fix behaviour rather than to a new failure. Add a third
gap by adding a row to the map; drop a row as soon as Flutter ships that
locale.

## Similarity

`StringSimilarity.combined(titleA, titleB, subtitleA, subtitleB)` weighs a
Levenshtein title score at 0.6 and a Jaro-Winkler subtitle score at 0.4.
Titles are normalised first: everything after the first `;` or `:` is dropped,
so *"Frankenstein; or, the modern prometheus"* and *"Frankenstein"* score 1.0.
Two absent subtitles score 1.0 — missing metadata on both sides is not
evidence against a match — while one absent subtitle scores 0.0.

`StringSimilarityConfig.highConfidenceThreshold` (0.85) and
`lowConfidenceThreshold` (0.65) are mutable statics on purpose: a debug panel
writes them while the app runs and every read site sees the change on the next
comparison.

## Migrating from fablum

| fablum | carina |
|---|---|
| `AppLogger` | `CarinaLogger` |
| `AppLogger.epub(m)` / `.pdf(m)` / `.db(m)` / `.opds(m)` / `.tts(m)` / `.premium(m)` | `CarinaLogger.debug(m, channel: 'EPUB')` and so on |
| `AppLogger.warning(m, error: e)` — `dynamic error` | `CarinaLogger.warning(m, error: e)` — `Object? error` |
| `Observability.crashReporter` read inside the logger | `CarinaLogger.sink`, registered from outside |
| `BookSimilarity` | `StringSimilarity` |
| `BookSimilarityConfig` | `StringSimilarityConfig` |
| `BookSimilarity.authorScore(a, b)` | `StringSimilarity.subtitleScore(a, b)` |
| `combined(titleA, titleB, authorA, authorB)` | `combined(titleA, titleB, subtitleA, subtitleB)` |
| `redactSecrets`, `resolveLocale`, both fallback delegates | unchanged |

One behavioural difference worth knowing about: fablum's caller-location
prefix matched `package:fablum/…` frames only and printed `[unknown]` for
everything else. Carina matches any Dart frame and skips its own, so a log
line from a plugin or from the app shows the real file and line.
