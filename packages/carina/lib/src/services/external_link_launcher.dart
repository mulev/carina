import 'package:url_launcher/url_launcher.dart';

/// How a URL is handed to the platform. Matches `launchUrl`, which is what
/// production uses; a test passes a closure instead and records the call.
typedef ExternalUrlLaunch = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens [url] in the platform browser, if it is a web address at all.
///
/// Anything that is not `http` or `https` is dropped: the strings reaching this
/// function come from help pages, feeds and store metadata, and a `mailto:`,
/// `file:` or `intent:` among them must never be handed to the launcher.
Future<void> launchExternalWebUrl(
  String url, {
  ExternalUrlLaunch launch = launchUrl,
}) async {
  final uri = Uri.parse(url);
  if (uri.scheme != 'http' && uri.scheme != 'https') return;
  await launch(uri, mode: LaunchMode.externalApplication);
}
