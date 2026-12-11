## Summary

What changed, and why.

## Linked issue

Closes #

## Checks

- [ ] Tests added for new behaviour, or ported tests pass unchanged except for
      the import path and renamed domain vocabulary — if a ported test needed
      real changes, say which and why in the summary
- [ ] `flutter test` passes
- [ ] `flutter analyze --fatal-infos --fatal-warnings` is clean
- [ ] `dart format .` reports no changes
- [ ] No `package:flureadium` import in `lib/`, and no new copyleft dependency
- [ ] No file over 300 LOC, or the summary argues why the cohesive form wins
- [ ] Docs under `docs/` updated for the subsystem this touches
