import 'package:flutter/widgets.dart';

/// An app-declared filter dimension's values, standing in for fablum's
/// `BookGenre`.
///
/// Twenty-two of them, as the donor has, so a chip row built over the whole
/// list overflows a test viewport and the pinned-layout cases have something
/// to pin. A suite that needs only a couple takes any two.
enum Flavour {
  /// Sorts first in English.
  adventure('Adventure'),

  /// Filler.
  biography('Biography'),

  /// Sorts before [children] in English and after it in Dutch.
  business('Business'),

  /// Sorts after [business] in English and before it in Dutch.
  children('Children'),

  /// Filler.
  classics('Classics'),

  /// Filler.
  comedy('Comedy'),

  /// Filler.
  fantasy('Fantasy'),

  /// One of the two values the short-list cases use.
  fiction('Fiction'),

  /// Filler.
  health('Health'),

  /// Filler.
  history('History'),

  /// Filler.
  horror('Horror'),

  /// Listed first by the ordering case, to prove the row sorts.
  mystery('Mystery'),

  /// Filler, and the one hyphenated label.
  nonFiction('Non-Fiction'),

  /// Filler.
  philosophy('Philosophy'),

  /// Filler.
  poetry('Poetry'),

  /// Filler.
  politics('Politics'),

  /// Filler.
  religion('Religion'),

  /// Filler.
  romance('Romance'),

  /// The second of the two values the short-list cases use.
  science('Science'),

  /// The value the sheet suite withholds, to prove a sheet offers only what
  /// its dimension declares.
  technology('Technology'),

  /// Filler.
  travel('Travel'),

  /// Sorts last, far off the right edge of an overflowing row.
  youngAdult('Young Adult');

  const Flavour(this.english);

  /// How an English-speaking app words this value.
  final String english;
}

/// The two values whose Dutch wording reverses their English order.
const _dutch = {Flavour.business: 'Zakelijk', Flavour.children: 'Kinderboeken'};

/// What an app's own `valueLabel` looks like: locale-aware, and entirely the
/// app's business — carina never learns that these are flavours.
String flavourLabel(BuildContext context, Flavour value) =>
    Localizations.localeOf(context).languageCode == 'nl'
    ? (_dutch[value] ?? value.english)
    : value.english;
