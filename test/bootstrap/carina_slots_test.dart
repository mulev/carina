import 'package:carina/carina.dart';
import 'package:carina/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _home(BuildContext context) => const Text('home');

Widget _splash(BuildContext context) => const Text('app splash');

void main() {
  group('CarinaSlots', () {
    testWidgets('the default splash is a spinner and no words', (tester) async {
      const slots = CarinaSlots(home: _home);

      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: slots.splash)),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('an app-supplied splash replaces the default', (tester) async {
      const slots = CarinaSlots(home: _home, splash: _splash);

      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: slots.splash)),
      );

      expect(find.text('app splash'), findsOneWidget);
    });

    test('paywall and guidance are unmounted until an app fills them', () {
      const slots = CarinaSlots(home: _home);

      expect(slots.paywall, isNull);
      expect(slots.guidanceOverlay, isNull);
      expect(identical(slots.errorSurface, buildCarinaErrorSurface), isTrue);
    });
  });

  group('buildCarinaErrorSurface', () {
    test('keeps Flutter\'s red box in a debug build', () {
      expect(kDebugMode, isTrue, reason: 'flutter test runs in debug');

      final surface = buildCarinaErrorSurface(
        FlutterErrorDetails(exception: StateError('boom')),
      );

      expect(surface, isA<ErrorWidget>());
    });
  });

  group('CarinaErrorSurface', () {
    testWidgets('renders the message in the active locale', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: CarinaLocalizations.localizationsDelegates,
          supportedLocales: CarinaLocalizations.supportedLocales,
          home: CarinaErrorSurface(),
        ),
      );

      expect(
        find.text('Etwas ist schiefgelaufen. Bitte versuche es erneut.'),
        findsOneWidget,
      );
    });

    testWidgets('falls back to English with no Localizations above it', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: CarinaErrorSurface(),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });
  });
}
