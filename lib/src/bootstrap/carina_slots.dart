import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/carina_l10n_context.dart';

/// The widgets carina's shell mounts, with the fallbacks it uses when the app
/// supplies none.
///
/// Tier 4 of the override model: an app replaces a surface by passing a
/// builder, and opts a subsystem out by leaving its slot null.
final class CarinaSlots {
  /// Declares the slot set. Only [home] is required — an app without a first
  /// screen is not an app.
  const CarinaSlots({
    required this.home,
    this.splash = buildCarinaSplash,
    this.errorSurface = buildCarinaErrorSurface,
    this.paywall,
    this.guidanceOverlay,
  });

  /// The app's first screen, shown once the splash gate clears.
  final WidgetBuilder home;

  /// Shown until `CarinaConfig.onReady` and the splash floor both complete.
  final WidgetBuilder splash;

  /// Installed as `ErrorWidget.builder`. Takes no [BuildContext] because the
  /// framework calls it from places that have none.
  final Widget Function(FlutterErrorDetails details) errorSurface;

  /// The monetization host's paywall. Null means no paywall is installed.
  final WidgetBuilder? paywall;

  /// Wraps the shell's child with a guidance renderer. Null means no guidance
  /// is installed.
  final Widget Function(BuildContext context, Widget child)? guidanceOverlay;
}

/// Carina ships no logo, so the default splash is the app's own background
/// with a platform-shaped spinner. An app with branding overrides this slot.
Widget buildCarinaSplash(BuildContext context) => const Scaffold(
  body: SafeArea(child: Center(child: CircularProgressIndicator.adaptive())),
);

/// The default `ErrorWidget.builder`.
///
/// A debug build keeps Flutter's red box — it names the widget, the exception
/// and the frame, which is the most useful thing that can be on screen while
/// you are writing the code. A release build shows [CarinaErrorSurface].
Widget buildCarinaErrorSurface(FlutterErrorDetails details) => kDebugMode
    ? ErrorWidget.withDetails(message: details.exceptionAsString())
    : const CarinaErrorSurface();

/// One localized line, centred — what a release build shows in place of a
/// widget that failed to build.
///
/// Tolerates having no `Localizations` ancestor, because a build error can
/// escape before the shell is mounted; it renders English in that case rather
/// than throwing a second error on top of the first.
class CarinaErrorSurface extends StatelessWidget {
  /// Creates the release-build error surface.
  const CarinaErrorSurface({super.key});

  @override
  Widget build(BuildContext context) => Material(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.carinaL10n.bootstrapErrorSurfaceMessage,
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
