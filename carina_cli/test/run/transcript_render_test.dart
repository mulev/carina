import 'package:carina_cli/src/run/transcript_render.dart';
import 'package:test/test.dart';

void main() {
  test('a spinner that clears itself leaves only the status line', () {
    expect(
      renderTranscript('⡠\b⠤\b⠔\b\b \bRunning Xcode build...   \b\r\n'),
      'Running Xcode build...\n',
    );
  });

  test('the elapsed time lands over the margin, as SpinnerStatus.stop '
      'writes it', () {
    // frame, `\b` + next frame (tick), `\b \b` (finish → _clear(1)),
    // `\b` × 4 (stop), then the padded time.
    expect(
      renderTranscript(
        'Xcode build done.${' ' * 10}⡠\b⠤\b \b${'\b' * 4} 12,3s\r\n',
      ),
      'Xcode build done.${' ' * 7}12,3s\n',
    );
  });

  test(r'\r ESC[K replaces the spinner line with the next one', () {
    // Line 8 of the measured session.
    expect(
      renderTranscript(
        'Syncing files to device iPhone 16 Flutter Sim 18.3.1...      ⡠'
        '\r\x1B[Kflutter: [carina] debug log: /x.log\r\n',
      ),
      'flutter: [carina] debug log: /x.log\n',
    );
  });

  test('color codes print nothing and leading spaces stay', () {
    expect(
      renderTranscript('\x1B[36m  - permission_handler_apple\x1B[39m\r\n'),
      '  - permission_handler_apple\n',
    );
  });

  test('bold codes print nothing', () {
    expect(
      renderTranscript('\x1B[1manalyzer\x1B[22m 12.1.0\n'),
      'analyzer 12.1.0\n',
    );
  });

  test('CRLF becomes LF and trailing whitespace goes, inner tabs stay', () {
    expect(renderTranscript('a  \r\nb\tc\t \r\n'), 'a\nb\tc\n');
  });

  test('a last line without a newline is kept without one', () {
    expect(renderTranscript('a\r\nb'), 'a\nb');
  });

  test('a backspace at column 0 stays there', () {
    expect(renderTranscript('\b\bok\n'), 'ok\n');
  });

  test('a backspace steps back exactly one rune, past emoji and arrows', () {
    expect(renderTranscript('🐛 →⡠\b⠤\n'), '🐛 →⠤\n');
  });

  test('OSC sequences print nothing, whichever terminator ends them', () {
    expect(renderTranscript('\x1B]0;title\x07ok\n'), 'ok\n');
    expect(renderTranscript('\x1B]0;title\x1B\\ok\n'), 'ok\n');
  });

  test('ESC[K erases from the column, ESC[2K blanks the whole line', () {
    expect(renderTranscript('abcd\b\b\x1B[K\n'), 'ab\n');
    // The column survives the blanking, so the next rune lands at 3.
    expect(renderTranscript('abc\x1B[2Kd\n'), '   d\n');
  });

  test('two-byte escapes and stray control characters print nothing', () {
    expect(renderTranscript('a\x1B7b\x1B8\n'), 'ab\n');
    expect(renderTranscript('a\x04b\x07c\x7F\n'), 'abc\n');
    // C1 controls (U+0080–U+009F), CSI's single-rune form U+009B among them.
    expect(renderTranscript('a\u009Bb\u0085c\n'), 'abc\n');
  });

  test('nF escapes and DCS-family strings print nothing', () {
    expect(renderTranscript('a\x1B(Bb\n'), 'ab\n');
    expect(renderTranscript('a\x1BPq#0;1\x1B\\b\n'), 'ab\n');
    expect(renderTranscript('a\x1B_note\x07b\n'), 'ab\n');
  });

  test('a control rune cuts an unfinished escape short and still acts', () {
    expect(renderTranscript('x\x1B\ny\n'), 'x\ny\n');
    expect(renderTranscript('abc\x1B[\ndef\n'), 'abc\ndef\n');
  });
}
