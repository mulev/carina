import 'package:flutter/foundation.dart';

/// What the call site knows that the app root cannot.
///
/// A screen's own controllers are bound to that screen and disposed with it,
/// so what they know rides here per ask instead of being captured in a
/// closure that would outlive them.
class GuidanceContext {
  /// A situation reported by one call site.
  const GuidanceContext({
    this.anchorVisible = true,
    this.sessionTime = Duration.zero,
    this.signals = const {},
    this.inhibitors = const [],
  });

  /// Whether the surface carrying the control this lesson points at is on
  /// screen right now.
  ///
  /// A presentation aimed at a control the user cannot see teaches nothing,
  /// and nothing in carina reveals a surface to deliver one.
  final bool anchorVisible;

  /// How long the surface on screen right now has been open, unbanked.
  ///
  /// A stored counter only moves when the surface goes away, so a lesson
  /// gated on time spent is unreachable inside the session that earns it
  /// unless the live figure is added to the stored one.
  final Duration sessionTime;

  /// Live numbers the engine cannot read, under app-chosen names.
  final Map<String, num> signals;

  /// Reasons this call site specifically may not teach right now — a
  /// controller bound to this screen rather than to the app.
  final List<GuidanceInhibitor> inhibitors;

  /// The signal stored under [name], or zero when the call site did not
  /// report it.
  num signal(String name) => signals[name] ?? 0;
}

/// Something more important than a lesson, happening right now.
///
/// Carina knows of no such thing by name. An app that plays audio registers
/// one of these; an app that does not registers none. App-wide reasons go to
/// `GuidanceEngine.inhibitors`; a reason bound to one screen goes to that
/// screen's [GuidanceContext.inhibitors].
abstract interface class GuidanceInhibitor {
  /// What the `[Guidance]` refusal line prints — `audio_playing`, say.
  String get reason;

  /// Whether this reason applies right now. Read at the moment the engine
  /// decides, never cached.
  bool get isActive;

  /// Ticks when [isActive] may have changed; null when it never does.
  ///
  /// A refusal is the only thing standing between a lesson and the screen,
  /// and nothing else in carina can observe it lapsing: the engine reads
  /// [isActive] while answering an ask it did not start. A reason that can
  /// stop — a playback session — returns itself here, and `GuidanceHost`
  /// asks again once the last active one goes quiet. A constant reason
  /// returns null, and the host then binds nothing.
  Listenable? get changes;
}
