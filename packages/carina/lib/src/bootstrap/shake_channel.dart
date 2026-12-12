import 'dart:async';

import 'package:flutter/services.dart';

import '../utils/carina_logger.dart';

/// Emits once per shake the app's native side reports on [name].
///
/// Not `EventChannel.receiveBroadcastStream`: that reports a refused `listen`
/// through `FlutterError.reportError` rather than through the stream, and a
/// `MissingPluginException` reported that way fails the first frames of every
/// app whose `MainActivity` or `AppDelegate` never registered the channel.
/// An app with no shake input is not a broken app — the debug overlay has
/// whatever other triggers it was given — so the refusal is logged once and
/// the stream simply stays silent.
///
/// The protocol is the platform's own: `listen` to start, `cancel` to stop,
/// one message per event. The payload is ignored; a shake is the event.
Stream<void> shakeChannelStream(String name) {
  final channel = MethodChannel(name);
  final messenger = channel.binaryMessenger;
  late StreamController<void> controller;
  controller = StreamController<void>.broadcast(
    onListen: () async {
      messenger.setMessageHandler(name, (message) async {
        controller.add(null);
        return null;
      });
      try {
        await channel.invokeMethod<void>('listen');
      } on MissingPluginException {
        messenger.setMessageHandler(name, null);
        CarinaLogger.debug(
          'no native shake channel at $name; the debug overlay keeps its '
          'other triggers',
          channel: 'BOOTSTRAP',
        );
      }
    },
    onCancel: () async {
      messenger.setMessageHandler(name, null);
      try {
        await channel.invokeMethod<void>('cancel');
      } on MissingPluginException {
        // Nothing was listening, so nothing has to stop.
      }
    },
  );
  return controller.stream;
}
