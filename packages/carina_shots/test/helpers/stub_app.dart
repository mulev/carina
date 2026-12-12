import 'package:flutter/widgets.dart';

/// A stub app with a navigator and a locale, and nothing else.
///
/// `WidgetsApp` rather than `MaterialApp`: the default Material delegate
/// supports English only, so a locale sweep over anything else would not
/// resolve.
class StubApp extends StatelessWidget {
  /// Draws [home] in [locale].
  const StubApp({
    required this.locale,
    required this.home,
    super.key,
    this.supportedLocales = const [Locale('en'), Locale('de'), Locale('fr')],
  });

  /// The locale the app renders in.
  final Locale locale;

  /// The first screen.
  final Widget home;

  /// What the app would ship.
  final List<Locale> supportedLocales;

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF101010),
    locale: locale,
    supportedLocales: supportedLocales,
    localizationsDelegates: const [DefaultWidgetsLocalizations.delegate],
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondary) => builder(context),
    ),
    home: Directionality(textDirection: TextDirection.ltr, child: home),
  );
}
