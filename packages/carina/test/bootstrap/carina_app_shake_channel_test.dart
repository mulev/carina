import 'package:carina/carina.dart';
import 'package:carina/debug.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The shell subscribes to the app's native shake channel whenever the debug
/// overlay is on. Most apps never register that channel, and an app that has
/// no shake input is not a broken app.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('an app whose shake channel has no plugin still boots', (
    tester,
  ) async {
    // What a device does, which an unanswered channel in a test does not:
    // the platform refuses the `listen` outright. The exception used to
    // reach the framework's error handler through
    // `EventChannel.receiveBroadcastStream`, which reports it rather than
    // passing it to the stream, and it took the app's first frames with it —
    // on a device, and in every integration test that app runs.
    const channel = MethodChannel('dev.madbunnies.test/shake');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            channel,
            (call) async => throw MissingPluginException(
              'No implementation found for method ${call.method} on '
              'channel ${channel.name}',
            ),
          );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      CarinaApp(
        config: CarinaConfig(
          appId: 'dev.madbunnies.test',
          appName: 'Test',
          slots: CarinaSlots(home: (context) => const Text('home')),
          debugActions: (context) => CarinaDebugActions.builtIn,
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CarinaDebugOverlay), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
