# Design system

The `design_system` facet is carina's whole visual vocabulary: the tokens every
surface is drawn from, and the components built on them. One import reaches all
of it.

```dart
import 'package:carina/design_system.dart';
```

## Pages

- [Theme tokens](theme-tokens.md) — colours, typography, spacing, radii,
  shadows, `CarinaTheme` and the override hook an app uses to change any of it
  without forking carina.
- [Components — input & surfaces](components.md) — `CarinaButton`,
  `CarinaIconButton`, `CarinaTextField`, `CarinaSearchField`, `CarinaAppBar`,
  `CarinaDialog`, `CarinaBottomSheet`, `CarinaChip`,
  `CarinaSettingSwitchRow`.

## Two rules the facet is built on

**Nothing in here knows your domain.** A component takes strings, callbacks and
widgets; it never takes a model, and it never formats one. A widget that needs
to know what an item *is* belongs in a feature facet, not here.

**Every symbol carries the `Carina` prefix.** Material exports `Chip`,
`AppBar`, `Dialog` and `BottomSheet`, and carina's components are meant to be
imported alongside `package:flutter/material.dart` with no prefix and no `show`
clause.
