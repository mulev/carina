import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/9.9.9 (+https://example.test/)';

/// The app a bootstrap would build: theme mode and locale read from the two
/// notifiers, rebuilt whenever either one fires.
Widget _appUnderTest(GlobalKey<ScaffoldState> key) => ListenableBuilder(
  listenable: Listenable.merge([
    ThemeModeNotifier.instance,
    LocaleNotifier.instance,
  ]),
  builder: (context, _) => MaterialApp(
    theme: ThemeData.light(),
    darkTheme: ThemeData.dark(),
    themeMode: ThemeModeNotifier.instance.mode,
    locale: LocaleNotifier.instance.locale,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('en'), Locale('fr')],
    home: Scaffold(key: key),
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'app_theme_mode': 'dark'});
    ThemeModeNotifier.resetForTesting();
    LocaleNotifier.resetForTesting();
    CarinaLogger.enableTestMode();
  });

  tearDown(() {
    HttpService.resetForTesting();
    CarinaLogger.disableTestMode();
  });

  testWidgets('theme mode and locale reach the widget tree', (tester) async {
    final key = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(_appUnderTest(key));

    await ThemeModeNotifier.instance.initialize();
    await tester.pumpAndSettle();

    expect(
      Theme.of(key.currentContext!).brightness,
      Brightness.dark,
      reason: 'the saved preference decides the first frame',
    );

    await ThemeModeNotifier.instance.toggle();
    await tester.pumpAndSettle();

    expect(Theme.of(key.currentContext!).brightness, Brightness.light);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_theme_mode'), 'light');

    LocaleNotifier.instance.setLocale(const Locale('fr'));
    await tester.pumpAndSettle();

    expect(Localizations.localeOf(key.currentContext!), const Locale('fr'));
  });

  testWidgets('the configured User-Agent is what goes on the wire', (
    tester,
  ) async {
    final requests = <http.BaseRequest>[];
    HttpService.configure(
      userAgent: _testUserAgent,
      httpClient: MockClient.streaming((request, _) async {
        requests.add(request);
        return http.StreamedResponse(const Stream.empty(), 200);
      }),
    );

    await HttpService.instance.get(Uri.parse('https://example.test/feed'));

    expect(requests.single.headers['User-Agent'], _testUserAgent);
    expect(
      requests.single.headers['User-Agent'],
      isNot(HttpService.defaultUserAgent),
    );
  });
}
