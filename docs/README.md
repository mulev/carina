# Carina documentation

Carina's docs are grouped into numbered sections. The number is the reading
order, not a priority: a new contributor reads `01` first and `06` last. One
page per subsystem, written by the phase that lands that subsystem — a page
that describes code which does not exist yet is worse than no page.

## Sections

| Section | Holds | Today |
|---|---|---|
| `getting-started/` | The path from no Flutter project to a running app. Unnumbered because it is a path, not reference material — read it once and never again | [installation.md](getting-started/installation.md), [first-app.md](getting-started/first-app.md), [carina-yaml.md](getting-started/carina-yaml.md), [first-run.md](getting-started/first-run.md) |
| `01-product/` | What carina is for, and what it refuses to do | Not written yet |
| `02-architecture/` | Package layout, facets, data flow, subsystem design | [overview.md](02-architecture/overview.md) — start here, [package-layout.md](02-architecture/package-layout.md), [bootstrap.md](02-architecture/bootstrap.md), [utils.md](02-architecture/utils.md), [item-contract.md](02-architecture/item-contract.md), [item-store.md](02-architecture/item-store.md), [progress-tracking.md](02-architecture/progress-tracking.md), [image-pipeline.md](02-architecture/image-pipeline.md), [acquisition.md](02-architecture/acquisition.md), [catalog.md](02-architecture/catalog.md), [opds-dialect.md](02-architecture/opds-dialect.md), [viewer.md](02-architecture/viewer.md), [monetization.md](02-architecture/monetization.md), [observability.md](02-architecture/observability.md), [services.md](02-architecture/services.md), [guidance.md](02-architecture/guidance.md), [help.md](02-architecture/help.md), [bootstrap-seams-gate.md](02-architecture/bootstrap-seams-gate.md), [adoption-state-gate.md](02-architecture/adoption-state-gate.md), [state-keys-gate.md](02-architecture/state-keys-gate.md) |
| `03-design-system/` | Tokens, theme, components | [overview.md](03-design-system/overview.md), [theme-tokens.md](03-design-system/theme-tokens.md), [components.md](03-design-system/components.md), [bottom-edge-contract.md](03-design-system/bottom-edge-contract.md), [anchor-keys-gate.md](03-design-system/anchor-keys-gate.md) |
| `04-collection/` | The cards an item renders as, the view that lists them, the chrome around it | [cards.md](04-collection/cards.md), [collection-view.md](04-collection/collection-view.md), [collection-chrome.md](04-collection/collection-chrome.md) |
| `04-development/` | Setup, constraints, dependencies, localization, debug tools, the command line | [toolchain.md](04-development/toolchain.md), [dependencies.md](04-development/dependencies.md), [localization.md](04-development/localization.md), [debug-tools.md](04-development/debug-tools.md), [cli.md](04-development/cli.md), [new.md](04-development/new.md), [sync.md](04-development/sync.md), [devices.md](04-development/devices.md), [store-assets.md](04-development/store-assets.md), [migrating-an-existing-app.md](04-development/migrating-an-existing-app.md), [doctor-sync-gate.md](04-development/doctor-sync-gate.md), [sync-filedescription-gate.md](04-development/sync-filedescription-gate.md); setup lives in [`CONTRIBUTING.md`](../CONTRIBUTING.md) |
| `05-testing/` | Test harness, fixtures, the package-level invariants, how a run is ordered, the device-bound suite, the validator gates | [test-harness.md](05-testing/test-harness.md), [running-tests.md](05-testing/running-tests.md), [integration-tests.md](05-testing/integration-tests.md), [validators.md](05-testing/validators.md) |
| `06-deployment/` | Publishing, versioning, release checklist | Arrives with the first real release |
| `migration/` | One page per app that moved onto carina, and what the move cost | [komiro.md](migration/komiro.md) |

A section directory appears when its first page does. An index entry pointing
at a file that does not exist is a broken index, so add the row and the page in
the same change.

Facet pages sit at the docs root until a numbered section claims them:
[layout.md](layout.md).

[`02-architecture/overview.md`](02-architecture/overview.md) also ships as
[`overview.html`](02-architecture/overview.html): the same markdown, embedded
in a self-contained page that renders its diagrams and builds a table of
contents. Open it in a browser. It is written by
`dart run tool/build_architecture_html.dart`, run from the repo root, and
`packages/carina/test/docs/architecture_html_test.dart` fails when the two
drift.

## Conventions

- Bare `lib/`, `test/` and `example/` paths in these pages are in
  `packages/carina/`. Every other package is named by its directory:
  `packages/carina_cli/`, `packages/carina_shots/`, `packages/carina_iap/`,
  `packages/carina_firebase/`.
- One page per subsystem, named for the subsystem: `observability.md`, not
  `overview-of-logging-and-crash-reporting.md`.
- The page that defines a rule is the only place that rule is written. Other
  pages link to it rather than restating it, so there is never a second copy to
  drift.
- Code samples compile against the published API, not against `lib/src/`.
- Prose is for the reader who has to change the code six months from now.

## Start here

- [Getting started](getting-started/installation.md) — building an app *on*
  carina rather than changing carina. Four pages, in order.
- [Package layout](02-architecture/package-layout.md) — where source, barrels,
  tests and docs go, and which facet belongs to which phase. Every change to
  carina reads this one first.
- [Contributing](../CONTRIBUTING.md) — setup, style, and what a reviewable
  change looks like.
