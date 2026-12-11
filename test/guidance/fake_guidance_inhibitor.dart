import 'package:carina/guidance.dart';
import 'package:flutter/foundation.dart';

/// An inhibitor a test can turn on and off.
///
/// Replaces the donor's `fake_playback_session.dart`: fablum's engine took two
/// `PlaybackSession` collaborators, and carina takes a list of these instead,
/// so the suppression rows that named audio and speech are now one fake each.
class FakeGuidanceInhibitor extends ChangeNotifier
    implements GuidanceInhibitor {
  /// An inhibitor that prints [reason] and starts inactive.
  FakeGuidanceInhibitor(this.reason);

  @override
  final String reason;

  @override
  bool isActive = false;

  @override
  Listenable get changes => this;

  /// Announces that [isActive] may have moved. A real reason not to teach —
  /// a playback session, say — does this itself.
  void notify() => notifyListeners();
}
