# Services

Six small things every app needs and nobody wants to write twice: is there
internet, send this request, which theme, which locale, open this link, and
remember the theme between launches.

```dart
import 'package:carina/services.dart';
```

## Layout

```
lib/
├── services.dart                      # the facet barrel
└── src/services/
    ├── connectivity_service.dart      # is the network usable right now
    ├── http_service.dart              # one client, one deadline, one User-Agent
    ├── theme_mode_notifier.dart       # the mode a MaterialApp renders
    ├── theme_preference_service.dart  # that mode, on disk
    ├── locale_notifier.dart           # an in-memory language override
    └── external_link_launcher.dart    # http(s) out to the platform browser
```

Nothing here holds a business rule. The connectivity probe host and the retry
budget are carina's, the app's identity and its theme are the app's.

## 1. Set the User-Agent. This one is not optional.

`HttpService` refuses to guess who you are: `userAgent` is a required
constructor parameter, and the app-wide service is installed once at startup.

```dart
HttpService.configure(
  userAgent: 'Komiro/1.4.0 (+https://example.app/; support@example.app)',
);
```

Do it before any carina subsystem sends anything.

Why it matters: Project Gutenberg's OPDS terms, and the terms of most public
feeds, require a User-Agent that names the application and carries a contact
address. Traffic nobody can attribute is the traffic operators rate-limit
first.

Skip `configure` and carina still sends something truthful —
`HttpService.defaultUserAgent`, which is `Carina
(+https://github.com/mulev/carina)` — and logs a warning the first time it
builds that fallback. It is a placeholder, not a default you can ship: it names
the framework, not your app.

The placeholder deliberately carries **no version**. Carina's version lives in
`pubspec.yaml` and nowhere else; a copy of it in Dart source would drift at the
next release, which is exactly why `lib/carina.dart` has no `carinaVersion`
constant. `test/services/http_service_user_agent_test.dart` fails if any file
under `lib/` starts carrying one.

### What `HttpService` does with a request

| Call | Deadline covers | Retries |
|---|---|---|
| `get` | headers **and** body | transient transport errors, `defaultMaxAttempts` = 2, 250 ms × attempt backoff |
| `head` | headers only; the body is drained | none |
| `getStreamed` | headers only, so a long download is never cut off mid-transfer | none |

The deadline is not a `Future.timeout`. Every request is an
`http.AbortableRequest` whose trigger the service owns, so when the clock runs
out the request is cancelled rather than abandoned with a socket still open. An
abort surfaces as `TimeoutException`, which is what the retry loop classifies
as transient.

The client is shared and never closed — not the persistent `IOClient` the
service builds for itself, and not one you pass in. Tests pass their own and
assert on what arrived.

`DownloadProgress` ships with the file: bytes received, bytes expected, and a
`percentage` that answers 0 instead of dividing by zero when the server sent no
`content-length`.

## 2. Ask `canUseNetwork`, not `isOnline`

`ConnectivityService` publishes two different facts and they are not
interchangeable:

- `isOnline` — does this **device** have internet?
- `canUseNetwork` — may **this app** send right now?

A caller about to issue a request wants the second one. The difference is the
foreground: Android firewalls a backgrounded app's sockets, so a probe taken
then measures the firewall and says nothing about the network.

```dart
if (ConnectivityService.instance.canUseNetwork) {
  await fetchTheFeed();
}

ConnectivityService.instance.canUseNetworkStream.listen((usable) {
  if (usable) retryQueuedWork();
});
```

Each stream has its own job. `connectivityStream` reports the device's state,
which does not change when your app merely loses the foreground;
`canUseNetworkStream` reports whether work is possible at all.

Evidence is weighed, not relayed:

- no network interface at all (airplane mode) publishes `false` immediately —
  the platform is not guessing;
- a failed reachability probe publishes `false` only on the **second**
  consecutive failure, and any success resets the count;
- a background gap resets the count too, because a failure before a pause is
  not corroboration for one after it;
- a probe that resolves after the app has gone to the background is discarded.

Call `initialize()` once at startup, after `WidgetsFlutterBinding.ensureInitialized()`.
It takes the baseline and subscribes to both sources plus the app lifecycle.
On resume it re-reads the network itself, because both upstream sources are
edge-triggered and an edge the foreground gate dropped is never repeated.

### One probe host, and it is Cloudflare

`internet_connection_checker_plus` ships four default hosts, two of which are
sample-data endpoints (`jsonplaceholder.typicode.com`, `pokeapi.co`). A traffic
capture of a shipping app should not show it calling a Pokémon API, so carina
replaces all four with one: `https://one.one.one.one`. Reachability is the
business that endpoint is in, it answers HEAD, and it learns nothing about your
app beyond the request line. The package's 3-second HEAD timeout is kept.

That is a product decision, not a tuning knob, and there is no parameter for it
yet — an app that needs a different host gets one through carina's config tier,
where every other default is overridden.

## 3. Theme: a notifier that renders, a service that remembers

```dart
MaterialApp(
  themeMode: ThemeModeNotifier.instance.mode,
  // ...
);

await ThemeModeNotifier.instance.initialize();      // at startup
await ThemeModeNotifier.instance.toggle();          // from a settings row
```

`ThemeModeNotifier` is a `ChangeNotifier` holding the current `ThemeMode`.
`initialize()` loads the saved choice; `toggle()` flips and saves. `isDark` is
true only for `ThemeMode.dark` — when the mode is `system`, this object cannot
see which way the device resolved it, so pass what you can see:

```dart
await ThemeModeNotifier.instance.toggle(
  effectiveIsDark: Theme.of(context).brightness == Brightness.dark,
);
```

`ThemePreferenceService` is the disk half: `loadThemeMode()` and
`saveThemeMode()` over one `shared_preferences` key. Only `dark` and `light`
are ever written, because `system` is the absence of a choice and an unset key
already means that.

**The key is the literal `app_theme_mode`, and it stays that way.** It is
already domain-neutral, and fablum and komiro write it today. Prefixing it
`carina_` would silently reset the saved theme of every one of their users the
moment those apps migrate. Zero migration beats a tidier name.

## 4. Locale override

`LocaleNotifier` holds an optional `Locale` in memory — nothing is persisted,
so it is gone on restart. That suits a debug-overlay language picker or a
preview in settings, which is all it is for.

```dart
MaterialApp(locale: LocaleNotifier.instance.locale);

LocaleNotifier.instance.setLocale(const Locale('fr'));  // override
LocaleNotifier.instance.setLocale(null);                // back to the device
```

Setting the same locale twice notifies nobody.

## 5. External links

```dart
await launchExternalWebUrl('https://example.app/privacy/');
```

`http` and `https` go to the platform browser; everything else is dropped
without an error. The strings reaching this function come from help pages,
feeds and store metadata, and a `mailto:`, `file:` or `intent:` hiding among
them must never reach the launcher. Pass `launch:` to substitute the launcher
in a test.

## Testing against these services

Both singletons take an override, so nothing in a test touches a real socket:

```dart
HttpService.setInstanceForTesting(
  HttpService(userAgent: 'MyAppTest/1.0', httpClient: MockClient(...)),
);
ConnectivityService.setInstanceForTesting(ConnectivityService.forTesting(
  checkConnectivity: () async => [ConnectivityResult.wifi],
  connectivityChanges: Stream<List<ConnectivityResult>>.empty,
  hasInternetAccess: () async => true,
  statusChanges: Stream<InternetStatus>.empty,
  isForeground: () => true,
));
```

`HttpService.resetForTesting()` clears both the override and anything
`configure` installed. `ThemeModeNotifier.resetForTesting()` and
`LocaleNotifier.resetForTesting()` hand back pristine singletons.
`ConnectivityService.forTesting` takes all five seams plus a lifecycle listener
that defaults to none, so no `WidgetsBinding` is required.
