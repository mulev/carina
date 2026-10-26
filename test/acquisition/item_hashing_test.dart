// Ported from fablum/test/features/library/services/
// book_processing_isolate_hash_test.dart (217 lines). The four cases that
// asserted default fields on the donor's result bag do not port — carina's
// processing outcome carries no hash — and the rest call `hashFileStreamed`
// directly instead of reaching it through `processBookInBackground`. The
// digest-parity case and the 64 MB no-buffering case are the reason this port
// matters: every stored fingerprint in an existing library was produced by the
// donor's implementation.
import 'dart:io';
import 'dart:typed_data';

import 'package:carina/acquisition.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() => tempDir = Directory.systemTemp.createTempSync('carina_hash_'));
  tearDown(() => tempDir.deleteSync(recursive: true));

  test('the digest is 64 hex characters', () async {
    final path = '${tempDir.path}/a.bin';
    File(path).writeAsStringSync('content');

    expect(await hashFileStreamed(path), matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('SHA-256 is deterministic: same file produces same hash', () async {
    final path = '${tempDir.path}/deterministic.bin';
    File(path).writeAsStringSync('deterministic content');

    expect(await hashFileStreamed(path), await hashFileStreamed(path));
  });

  test('different file content produces different hash', () async {
    final a = '${tempDir.path}/a.bin';
    final b = '${tempDir.path}/b.bin';
    File(a).writeAsStringSync('content A');
    File(b).writeAsStringSync('content B');

    expect(await hashFileStreamed(a), isNot(await hashFileStreamed(b)));
  });

  test('the digest equals the sha256 of the file bytes', () async {
    // Pins the digest: every stored fingerprint in an existing library was
    // hashed by the donor's implementation.
    final path = '${tempDir.path}/book.bin';
    final bytes = Uint8List.fromList(
      List<int>.generate(4 * 1024 * 1024, (i) => (i * 31 + 7) & 0xff),
    );
    File(path).writeAsBytesSync(bytes);

    // 4 MB spans ~64 of File.openRead's chunks, covering chunk boundaries.
    // Kept small on purpose — a larger reference buffer here raises the
    // process high-water mark the next test measures against.
    expect(await hashFileStreamed(path), sha256.convert(bytes).toString());
  });

  test('hashing a 64 MB file does not buffer it in memory', () async {
    final path = '${tempDir.path}/big.bin';
    // Written a megabyte at a time so the test itself never holds the file.
    final sink = File(path).openWrite();
    final chunk = Uint8List(1024 * 1024);
    for (var i = 0; i < 64; i++) {
      sink.add(chunk);
    }
    await sink.close();

    final before = ProcessInfo.maxRss;
    final digest = await hashFileStreamed(path);
    final grew = ProcessInfo.maxRss - before;

    expect(digest, isNotEmpty);
    // ponytail: maxRss is a process-wide high-water mark, so this reads 0
    // whenever an earlier test in this file already peaked above 64 MB, and
    // would then pass even with readAsBytes restored. Nothing else here
    // allocates at that scale, which is what makes it hold. Upgrade path if
    // that stops being true: run the hash in its own process and measure that
    // one.
    expect(grew, lessThan(32 * 1024 * 1024));
  });

  test('a missing file is an error, not an empty digest', () async {
    expect(
      hashFileStreamed('${tempDir.path}/absent.bin'),
      throwsA(isA<FileSystemException>()),
    );
  });
}
