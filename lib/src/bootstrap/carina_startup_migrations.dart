import 'package:shared_preferences/shared_preferences.dart';

/// One one-time pass over an app's data.
final class CarinaMigration {
  /// Declares a pass. [id] is the persisted flag's key, so bump it (`…_v2`)
  /// when a pass must run again.
  const CarinaMigration({required this.id, required this.run, this.alreadyRan});

  /// Stable name, and the suffix of the ran-flag carina keeps for it.
  final String id;

  /// The pass itself.
  final Future<void> Function() run;

  /// Whether the pass is already done, asked only when carina's own flag is
  /// unset.
  ///
  /// An app adopting carina answers from the flag its released versions
  /// already wrote — carina never learns what that flag is. A pass the app
  /// ran years ago then does not run a second time, which for a pass that
  /// rewrites files or rows is the difference between an upgrade and an
  /// incident. A `true` answer is written into carina's ledger, so the app is
  /// asked once and the check can be dropped later.
  ///
  /// An answer that throws is reported to `onError` and the pass retries on
  /// the next launch: a read that failed is not permission to re-run
  /// something destructive.
  final Future<bool> Function()? alreadyRan;
}

/// Runs an app's one-time migrations once each, in order, after the shell's
/// first frame.
///
/// The app supplies the id and the pass; carina owns the bookkeeping, so a new
/// pass never has to invent a preference key.
final class CarinaStartupMigrations {
  /// Takes the [migrations] to run. [hasRun] and [markRun] default to a
  /// `SharedPreferences` ledger; pass your own to keep the flags elsewhere, or
  /// to test the runner without a platform channel.
  CarinaStartupMigrations({
    required this.migrations,
    Future<bool> Function(String id)? hasRun,
    Future<void> Function(String id)? markRun,
    this.onError,
    this.settleDelay = const Duration(seconds: 3),
  }) : _hasRun = hasRun ?? _prefsHasRun,
       _markRun = markRun ?? _prefsMarkRun;

  static const _flagPrefix = 'carina.migration.';

  /// The passes, in the order they run.
  final List<CarinaMigration> migrations;

  final Future<bool> Function(String id) _hasRun;
  final Future<void> Function(String id) _markRun;

  /// Receives a failed pass. Wire it to the crash reporter: a background pass
  /// must never crash startup, and an unflagged pass retries next launch.
  final void Function(String id, Object error, StackTrace stack)? onError;

  /// Paid between one pass and the next, whether or not the first one did any
  /// work.
  ///
  /// A skipped pass costs nothing itself, but the delay is not only about the
  /// pass before it: the frames after the first one are still being built,
  /// and a pass that starts immediately contends with them. An app that
  /// upgrades — every pass before this release already flagged — would
  /// otherwise run the next pass straight into its own first frames.
  final Duration settleDelay;

  /// Runs every pass whose flag is unset, in list order.
  Future<void> runPending() async {
    for (var i = 0; i < migrations.length; i++) {
      final migration = migrations[i];
      try {
        if (!await _hasRun(migration.id)) {
          final ranBeforeCarina = await migration.alreadyRan?.call() ?? false;
          if (ranBeforeCarina) {
            await _markRun(migration.id);
          } else {
            await migration.run();
            // Only a completed pass is flagged: an interrupted first run
            // retries.
            await _markRun(migration.id);
          }
        }
      } on Object catch (error, stack) {
        onError?.call(migration.id, error, stack);
      }
      if (i < migrations.length - 1) {
        await Future<void>.delayed(settleDelay);
      }
    }
  }

  static Future<bool> _prefsHasRun(String id) async =>
      (await SharedPreferences.getInstance()).getBool('$_flagPrefix$id') ??
      false;

  static Future<void> _prefsMarkRun(String id) async =>
      (await SharedPreferences.getInstance()).setBool('$_flagPrefix$id', true);
}
