import 'package:carina/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  group('launchExternalWebUrl', () {
    test('launches https URLs with external application mode', () async {
      Uri? launchedUri;
      LaunchMode? launchedMode;

      await launchExternalWebUrl(
        'https://example.test/privacy/',
        launch: (uri, {mode = LaunchMode.platformDefault}) async {
          launchedUri = uri;
          launchedMode = mode;
          return true;
        },
      );

      expect(launchedUri, Uri.parse('https://example.test/privacy/'));
      expect(launchedMode, LaunchMode.externalApplication);
    });

    test('launches http URLs with external application mode', () async {
      Uri? launchedUri;
      LaunchMode? launchedMode;

      await launchExternalWebUrl(
        'http://example.com/legal',
        launch: (uri, {mode = LaunchMode.platformDefault}) async {
          launchedUri = uri;
          launchedMode = mode;
          return true;
        },
      );

      expect(launchedUri, Uri.parse('http://example.com/legal'));
      expect(launchedMode, LaunchMode.externalApplication);
    });

    test('ignores non-web URL schemes', () async {
      var launchCount = 0;

      await launchExternalWebUrl(
        'mailto:support@example.test',
        launch: (uri, {mode = LaunchMode.platformDefault}) async {
          launchCount++;
          return true;
        },
      );

      expect(launchCount, 0);
    });
  });
}
