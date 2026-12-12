/// A failure a locale engine reports as one line on stderr.
///
/// The message is ready to print, prefix included, so the command does not
/// reformat what the engine decided to say.
class L10nError implements Exception {
  /// Wraps the ready-to-print [message].
  L10nError(this.message);

  /// The line to write to stderr.
  final String message;

  @override
  String toString() => message;
}
