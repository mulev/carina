// The fixture app's entry point. The doctor reads `lib/` as text, so this file
// carries the delegate symbol its localization check greps for rather than a
// compilable Flutter app — nothing in this tree is ever built.
//
// Spelled the way `carina new` writes it, so the fixture cannot drift from the
// brick and hide a check that passes only here.
//
//   localizationsDelegates: [
//     ...CarinaLocalizations.localizationsDelegates,
//   ],
void main() {}
