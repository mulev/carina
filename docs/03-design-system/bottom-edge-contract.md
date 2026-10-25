# The bottom-edge contract

The bottom of the window is shared ground. A toast wants to sit just above it.
A docked bar — a mini-player, a now-reading strip, a debug bar — is already
there. A floating action button hangs in the corner. None of the three can see
the others through the widget tree, because a toast is an `OverlayEntry` and
builds in the `Overlay` *above* the route's content: a sibling of, never a
descendant of, the subtree that holds the bar.

So carina coordinates them through two notifiers and one rule. This page is
the only place that rule is written.

## The three parties

| Party | Publishes | Reads |
|---|---|---|
| Docked app content | its own height → `CarinaBottomDock.instance` | nothing |
| The live toast stack | its reserved height → `CarinaToastController.instance` | `CarinaBottomDock` |
| A screen's body and FAB | nothing | `CarinaToastController` |

`CarinaBottomDock` publishes **inward**: app content that occupies the bottom
edge measures itself and writes its height there, so the overlay can lift
itself clear. `CarinaToastController` publishes **outward**: the stack writes
the toasts' combined height there, so the body and the FAB can lift themselves
clear. `CarinaToastStack` is the arbiter between them, computing each live
toast's `bottom` from the base inset it is handed.

Neither can be a `MediaQuery` value. Nothing in a toast's ancestry measures
the bar, and no `MediaQuery` inset reports it, because the bar is app content
rather than a system inset.

## What a screen does

```dart
Scaffold(
  body: CarinaToastBody(child: content),
  floatingActionButton: ValueListenableBuilder<double>(
    valueListenable: CarinaToastController.instance,
    builder: (context, reserved, child) => AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: reserved),
      child: child,
    ),
    child: CarinaFab.simple(onPressed: _add),
  ),
);
```

The FAB is wrapped by the screen rather than by `CarinaFab` itself: a FAB that
lifted itself would double up inside a body that is already lifting, and the
screen is the only place that knows which of the two it has.

## What a docked bar does

```dart
class _MiniPlayerState extends State<MiniPlayer> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    CarinaBottomDock.instance.value = _measuredHeight;
  }

  @override
  void dispose() {
    CarinaBottomDock.instance.value = 0;
    super.dispose();
  }
}
```

Publish the height measured from the **window's** bottom edge — inset and all,
if the bar paints through a transparent navigation bar. Republishing the same
number is free: `ValueNotifier`'s setter short-circuits on an equal value, so
a bar may write its height on every rebuild without waking a listener.

## Rule one: `max`, never `+`

A reader takes `max(systemInset, dock)`, never their sum:

```dart
CarinaToastStack.instance.bottomOffsetFor(
  id,
  math.max(bottomInset, CarinaBottomDock.instance.value),
);
```

A docked bar's published height is measured from the window's bottom edge and
therefore already spans any system inset it paints through. Adding them counts
that inset twice and leaves a nav-bar-sized gap between the toast and the bar
it is clearing — which is exactly the regression that produced this rule
upstream. `test/design_system/components/toast_stacking_test.dart` pins it
with a 48pt system inset under a 100pt dock and asserts the gap is 100 plus
`CarinaSpacing.lg`, not 148.

## Rule two: the dispatch is frame-safe

Both writers publish from `State.dispose`: the dock's zero when a bar
unmounts, the stack's removal when a toast disposes. `dispose` runs inside
`BuildOwner.lockState`, whose documented purpose is to stop `dispose` from
calling `setState` — so a listener told there cannot rebuild. In a debug build
the rebuild is *dropped*: `markNeedsBuild` throws before it marks the element
dirty and `ChangeNotifier` catches that per listener, so the listener is told
and nothing on screen changes. In release the throw is compiled out, the
element is marked dirty, and the rebuild waits for whatever frame happens
next.

`CarinaFrameSafeNotifier` moves only the dispatch, to the end of the frame.
All three notifiers mix it in. The value itself is always current for anyone
reading it synchronously, and a write from a post-frame callback, an animation
tick or an async callback notifies in the same turn it always did.

Deferring the dispatch rather than capturing the listener list is deliberate:
`super.notifyListeners()` reads the list as it stands when it runs, so a
listener that unsubscribed in the meantime — a `ValueListenableBuilder`
disposed in the same unmount — is never called, and `setState` after dispose
cannot happen.

The regression that produced this rule: a grid shelf kept removing the bottom
view padding after the docked bar was gone, leaving the FAB inside the system
inset.

## Where the toast reads its system inset

`CarinaToast` reads it from `View.of(overlay.context).padding.bottom`, divided
by the view's `devicePixelRatio` — not from `MediaQuery`.
`MediaQuery.removePadding`, which `Scaffold` applies to FAB children and to
dialogs, can zero both `padding.bottom` and `viewPadding.bottom` when they are
equal (no bottom navigation bar). `FlutterView.padding` is the raw OS inset
and is never edited by the widget tree, so the home-indicator height is right
wherever `show()` was called from.
