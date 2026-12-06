/// Where the renderer is in the byte stream.
enum _Mode { text, escape, csi, osc }

/// [raw] as the terminal showed it: one line per `\n`, no trailing spaces,
/// no control bytes.
///
/// `script(1)` records every byte `flutter run` wrote to the pty, and
/// flutter_tools animates (`base/logger.dart`, `AnonymousSpinnerStatus`): a
/// braille frame plus a backspace every 100 ms, `\r ESC[K` before a line that
/// replaces the spinner (`base/terminal.dart`, `clearAndReturnCode`), colors
/// and bold around warnings. Replaying them against one line buffer leaves
/// what was on screen. A backspace steps back one rune, `\r` returns to
/// column 0, a printable rune overwrites at the column, `ESC[K` erases from
/// the column to the end of the line and `ESC[2K` blanks it. Every other
/// escape sequence (CSI, OSC, DCS and the like), and every other control
/// character, prints nothing.
String renderTranscript(String raw) {
  final out = StringBuffer();
  final line = <int>[];
  final params = StringBuffer();
  var column = 0;
  var mode = _Mode.text;
  // `runes` is lazy: a long session runs to megabytes, so never `.toList()`.
  for (final rune in raw.runes) {
    // A control rune cuts an unfinished escape short and acts as itself, the
    // way a terminal treats `ESC` then a newline, or a lone `ESC[`.
    if (rune < 0x20 && (mode == _Mode.escape || mode == _Mode.csi)) {
      mode = _Mode.text;
    }
    switch (mode) {
      case _Mode.text:
        if (rune == 0x0A) {
          out.writeln(String.fromCharCodes(line).trimRight());
          line.clear();
          column = 0;
        } else if (rune == 0x0D) {
          column = 0;
        } else if (rune == 0x08) {
          if (column > 0) column--;
        } else if (rune == 0x1B) {
          mode = _Mode.escape;
        } else if (rune == 0x09 ||
            (rune >= 0x20 && rune != 0x7F && (rune < 0x80 || rune > 0x9F))) {
          // The column never passes the line's end: only a write advances
          // it, and both erases leave the line at least as long as it.
          if (column < line.length) {
            line[column] = rune;
          } else {
            line.add(rune);
          }
          column++;
        }
      case _Mode.escape:
        if (rune == 0x5B) {
          params.clear();
          mode = _Mode.csi;
        } else if (rune == 0x5D ||
            rune == 0x50 ||
            rune == 0x58 ||
            rune == 0x5E ||
            rune == 0x5F) {
          // OSC, DCS, SOS, PM, APC: a string up to BEL or `ESC \`.
          mode = _Mode.osc;
        } else if (rune > 0x2F) {
          // The final byte of a short escape, such as ESC 7 or ESC ( B;
          // 0x20-0x2F before it are intermediates and keep the escape open.
          mode = _Mode.text;
        }
      case _Mode.csi:
        if (rune < 0x40 || rune > 0x7E) {
          params.writeCharCode(rune);
        } else {
          if (rune == 0x4B && params.toString() == '2') {
            line.fillRange(0, line.length, 0x20);
          } else if (rune == 0x4B && column < line.length) {
            // ponytail: ESC[1K reads as ESC[K; flutter_tools writes only
            // ESC[K (terminal.dart:202). Split it out if a tool sends 1K.
            line.removeRange(column, line.length);
          }
          mode = _Mode.text;
        }
      case _Mode.osc:
        if (rune == 0x07) {
          mode = _Mode.text;
        } else if (rune == 0x1B) {
          mode = _Mode.escape; // ESC \ ends it; the escape case drops the \.
        }
    }
  }
  if (line.isNotEmpty) out.write(String.fromCharCodes(line).trimRight());
  return out.toString();
}
