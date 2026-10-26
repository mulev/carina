/// Puts [organization] into a copyright line, keeping everything else.
///
/// The macOS `.xcconfig` writes `Copyright © 2026 …` and the Windows resource
/// writes `Copyright (C) 2026 …`; both keep the year the file already carries,
/// so a run in January does not rewrite every tree on the planet, and both
/// keep their own symbol. A line this does not recognise comes back unchanged
/// rather than normalised — a hand-written notice is the app's, not sync's.
String copyrightLine(String existing, String organization) {
  final match = _shape.firstMatch(existing);
  return match == null ? existing : '${match[1]}$organization${match[3]}';
}

final _shape = RegExp(r'^(.*\b\d{4}\s+)(.*?)(\.\s*All rights reserved\.\s*)$');
