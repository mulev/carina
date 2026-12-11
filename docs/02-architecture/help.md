# Help

An in-app support surface: a hub of rows the app supplies, and a searchable
FAQ. Carina ships the structure; the app ships every word in it.

```dart
HelpSheet.show(
  context,
  // A builder, called on every build of the sheet. `feedback` is the sheet's
  // own controller: it lives exactly as long as the sheet does.
  contentBuilder: (context, feedback) => HelpContent(
    sections: [
      HelpSection(
        title: l.helpFeedbackTitle,                    // your ARB
        rows: [HelpCustomRow(child: FeedbackComposer(controller: feedback))],
      ),
      const HelpSection(rows: [HelpFaqRow()]),
      HelpSection(
        title: l.helpTabLegal,
        rows: [
          HelpActionRow(
            icon: Icons.privacy_tip_outlined,
            label: l.helpPrivacyPolicy,
            onTap: () => launchExternalWebUrl(privacyPolicyUrl),  // yours
          ),
          HelpActionRow(
            icon: Icons.refresh,
            label: l.helpShowTipsAgain,
            showChevron: false,                        // acts, does not navigate
            onTap: () {
              Navigator.of(context).pop();
              AppTips.instance.showTipsAgain();
            },
          ),
        ],
      ),
    ],
    faq: [
      HelpFaqEntry(
        category: l.helpFaqCategoryLibrary,
        question: l.helpFaqAddItemQ,
        answer: l.helpFaqAddItemA,
      ),
    ],
  ),
  // Optional: what says an answer's facts moved while the sheet is open.
  // The sheet rebuilds on it and asks `contentBuilder` again.
  refreshOn: unlockService,
);
```

`contentBuilder` is a builder rather than a value because an answer can quote
something that moves — a free-tier quota, a count of anything — and the sheet
is open while it moves. A sheet whose answers are fixed passes `content:` a
ready-built value instead, and rebuilds only on a view change.

## What carina will not hold

No question, no answer, no category name, no support address, no privacy URL.
The two donor apps each hard-coded all of it — a `support@` constant, two
legal URLs and 27 localized FAQ getters sitting inside the widget — and none
of it survives a second product. Their category lists are the proof the shape
is general and the content is not: komiro's is fablum's minus the audiobook
category, same widget either way.

Carina owns four strings, and they are all structural:

| Key | English | Where it renders |
|---|---|---|
| `helpTitle` | Help | sheet title on the hub |
| `helpFaq` | FAQ | FAQ view title, and the default label of a `HelpFaqRow` |
| `helpFaqSearchHint` | Search questions... | the FAQ search field |
| `helpFaqNoResults` | No matching questions found. | the FAQ empty state |

The back affordance takes its label from `MaterialLocalizations`, which
already translates "Back" in every locale carina ships — a fifth carina key
would be a copy of a string Flutter maintains.

## The content model

| Type | Holds |
|---|---|
| `HelpContent` | the hub's `sections`, and the `faq` entries behind them |
| `HelpSection` | an optional upper-cased `title` and its `rows` |
| `HelpActionRow` | icon, label and an `onTap` that runs app code |
| `HelpFaqRow` | the row that opens the FAQ view |
| `HelpCustomRow` | any app widget, dropped into the list where the app put it |
| `HelpFaqEntry` | `question`, `answer`, optional `category` and `link` |
| `HelpFaqLink` | a label and an `onFollow` callback under an answer |

`HelpRow` is sealed, so a row kind added later cannot compile until every
renderer handles it.

Three consequences worth knowing before you assemble content:

- **A `HelpFaqRow` with an empty `faq` list renders nothing.** A row that opens
  an empty view is worse than no row, the same reasoning as `showChevron`.
- **Entries group by category in first-appearance order**, entry order kept
  inside each group. Entries with no category form their own untitled group,
  wherever the first of them appears.
- **Search matches question text and answer text**, case-insensitively. A group
  the query empties disappears with its header.

`HelpFaqLink` carries a callback, never a `Uri`: carina owns no launcher, and
an app may want in-app navigation instead of an external open. That is what
keeps this facet off `url_launcher` and off the `services` facet.

## Two things apps ask for

**A composer, or any widget carina does not have.** Pass it as a
`HelpCustomRow`. The donor's feedback box — a text field, a Send button and a
`mailto:` with the app's own address and subject line — is an app widget in
the hub's list, not a carina component. Its `TextEditingController` is
carina's: the sheet creates one, hands it to `contentBuilder` and disposes it
with its own state. Do not create one beside the call to `show` and dispose it
when the returned future completes — that future completes when the dismissal
transition starts, and every widget in the sheet is still mounted and still
building for the rest of it.

**An answer that reacts to app state.** Wrap `HelpFaqView` in your own
`ListenableBuilder` and hand it a fresh entry list. Carina's answers are plain
strings and the view holds no state but the query, so a rebuild is the whole
mechanism. fablum's free-tier answers quote a cap that moves while help is on
screen; that is the worked example.

## Sheet sizing

`HelpSheet.show` opens the sheet at **0.85** of the surface and caps it there.
It passes no minimum, so `CarinaBottomSheet.show`'s default of **0.4** is the
floor. Between the two the sheet rests wherever a drag releases it: there is no
intermediate detent, and `snap`/`snapSizes` are deliberately absent because the
donor app had none either. A drag that reaches the floor dismisses the sheet —
`DraggableScrollableSheet` pops the route from inside the drag on
`shouldCloseOnMinExtent` — so on an 852 pt screen about 383 pt of travel closes
it.

Where the drag starts decides which of those applies. A drag on the
**scrollable body** resizes the sheet: it reaches the `ScrollController`
`show`'s builder hands out, `DraggableScrollableSheet` turns the movement into
extent, and the sheet rests where the finger let go. A drag on the **handle bar
or the header row** does not: those sit outside the scrollable, so the modal
route claims the gesture instead, and anything short of dismissal animates the
route back — the sheet returns to the extent it opened at. That is Flutter's
`enableDrag` default on `showModalBottomSheet`, and carina has not changed it;
`enableDrag` is the single argument that carries the split, so turning it off
would make the handle resize the sheet on every carina sheet at once.

## Hub without a sheet

`HelpSheet` is the small-screen presentation of two public widgets. An app
with room for a help page embeds `HelpHubView` and `HelpFaqView` directly and
routes between them itself — which is what a tablet layout wants, and why both
views take an optional `ScrollController` rather than owning one.

On Android, system back from the FAQ view returns to the hub instead of
dismissing the sheet. The platform is read through `defaultTargetPlatform`, so
the behaviour works on web and is testable.

## Migrating the donor apps

**fablum** — `features/help/` goes. The feedback composer becomes an app
widget passed as a `HelpCustomRow`; the three legal rows become
`HelpActionRow`s wired to the app's own launcher and `showLicensePage`; the
"Show tips again" row becomes a `HelpActionRow` with `showChevron: false`, so
`onShowTipsAgain` stops being a parameter of the sheet. The 27 FAQ getters
stay in fablum's ARBs and arrive as `HelpFaqEntry` values, with the two
free-tier answers rebuilt from fablum's own `ListenableBuilder`.

**komiro** — the same four files, minus the audiobook category and the
free-tier answers, and `onReplayOnboarding` instead of `onShowTipsAgain` —
also a `HelpActionRow`. komiro's hub padded symmetrically where fablum added
the bottom system inset; carina keeps fablum's, so komiro's last row stops
hiding behind the gesture bar.

## See also

- [Localization](../04-development/localization.md) — how carina's strings and
  the app's share one tree.
- [Guidance](guidance.md) — the other surface that teaches, and the one that
  owns re-arming tips.
