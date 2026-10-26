// Shared fixture for the three ported download-service suites, in place of
// the donor's `book_download_service_test_harness.dart`. Carina fakes
// `http.Client` with the classes the http package already ships, the way
// `test/services/http_service_test.dart` does, so no suite needs codegen.
import 'dart:io';
import 'dart:typed_data';

import 'package:carina/acquisition.dart';
import 'package:carina/services.dart';
import 'package:http/http.dart' as http;

export 'dart:async' show TimeoutException;
export 'dart:io' show Directory, File, SocketException;
export 'dart:typed_data' show Uint8List;

export 'package:carina/acquisition.dart';
export 'package:carina/services.dart' show DownloadProgress, HttpService;
export 'package:http/http.dart' show ClientException, StreamedResponse;

/// Answers whatever the suite scripted, per HTTP method.
///
/// The service reaches the network only through [HttpService], and
/// [HttpService] only through one `http.Client`, so scripting that client is
/// how a case drives a HEAD probe and a streamed GET without a server.
class ScriptedClient extends http.BaseClient {
  /// Answers HEAD with [onHead] and GET with [onGet].
  ScriptedClient({this.onHead, this.onGet});

  /// What a HEAD probe gets back, or null to fail the case loudly.
  Future<http.StreamedResponse> Function(Uri uri)? onHead;

  /// What the streamed GET gets back.
  Future<http.StreamedResponse> Function(Uri uri)? onGet;

  /// Every request the service sent, in order.
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    final handler = request.method == 'HEAD' ? onHead : onGet;
    if (handler == null) {
      throw StateError('No ${request.method} scripted for ${request.url}');
    }
    return handler(request.url);
  }
}

/// A service wired to a scripted client and a temp directory the case owns.
class DownloadHarness {
  /// Builds the service over [acceptance], defaulting to [testAcceptance],
  /// saving into [temporaryDir] when the case owns one.
  DownloadHarness({DownloadAcceptance? acceptance, Directory? temporaryDir})
    : client = ScriptedClient() {
    service = ItemDownloadService(
      acceptance: acceptance ?? testAcceptance,
      httpService: HttpService(userAgent: 'CarinaTest/1.0', httpClient: client),
      temporaryDirectory: () async => temporaryDir ?? Directory.systemTemp,
    );
  }

  /// The client every scripted response comes from.
  final ScriptedClient client;

  /// The service under test.
  late final ItemDownloadService service;

  /// Scripts a HEAD that answers [status] with [headers].
  void headAnswers({int status = 200, Map<String, String> headers = const {}}) {
    client.onHead = (_) async => http.StreamedResponse(
      const Stream<List<int>>.empty(),
      status,
      headers: headers,
    );
  }

  /// Scripts a GET that streams [body] with [status].
  void getAnswers(List<int> body, {int status = 200}) {
    client.onGet = (_) async => http.StreamedResponse(
      Stream.value(body),
      status,
      headers: {'content-length': body.length.toString()},
    );
  }
}

/// The format list a consuming app would declare.
///
/// `.cbz` and `.divina` are deliberately absent: the donor's two dormant-MIME
/// cases prove that a type the app did not declare is refused, and in carina
/// that list is the app's, not the framework's.
final testAcceptance = DownloadAcceptance(
  extensions: const {'.epub', '.pdf', '.audiobook'},
  mimeTypes: const {
    'application/epub+zip': '.epub',
    'application/pdf': '.pdf',
    'application/audiobook+zip': '.audiobook',
  },
  validateBytes: (extension, head) => switch (extension) {
    '.pdf' => _startsWith(head, validPdfMagicBytes),
    _ => _startsWith(head, zipMagicBytes),
  },
);

bool _startsWith(List<int> bytes, List<int> prefix) =>
    bytes.length >= prefix.length &&
    Iterable<int>.generate(prefix.length).every((i) => bytes[i] == prefix[i]);

/// `%PDF` — what a PDF must start with.
final validPdfMagicBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);

/// `PK\x03\x04` — the ZIP signature an EPUB or audiobook starts with.
final zipMagicBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);

/// A body that passes the EPUB check, padded past the 8-byte probe.
List<int> epubBody({int padding = 100}) => [
  ...zipMagicBytes,
  ...List.filled(padding, 0x00),
];

/// A body that passes the PDF check.
List<int> pdfBody({int padding = 100}) => [
  ...validPdfMagicBytes,
  ...List.filled(padding, 0x00),
];

/// A body with neither signature.
List<int> invalidBody({int padding = 100}) => [
  0x00,
  0x00,
  0x00,
  0x00,
  ...List.filled(padding, 0x00),
];
