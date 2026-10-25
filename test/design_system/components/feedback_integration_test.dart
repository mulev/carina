import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// App content occupying the window's bottom edge: publishes its height while
/// mounted and its zero from `dispose`, which is where the frame-safe dispatch
/// earns its keep.
class _DockedBar extends StatefulWidget {
  const _DockedBar({required this.height});

  final double height;

  @override
  State<_DockedBar> createState() => _DockedBarState();
}

class _DockedBarState extends State<_DockedBar> {
  @override
  void initState() {
    super.initState();
    CarinaBottomDock.instance.value = widget.height;
  }

  @override
  void dispose() {
    CarinaBottomDock.instance.value = 0;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: const ColoredBox(color: Colors.teal),
  );
}

/// The FAB a screen with toasts has to build: the same reservation
/// [CarinaToastBody] applies to the body, applied to the button.
class _LiftedFab extends StatelessWidget {
  const _LiftedFab();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: CarinaToastController.instance,
    builder: (context, height, child) => AnimatedPadding(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: height),
      child: child,
    ),
    child: CarinaFab.expandable(
      semanticLabel: 'Open actions',
      actions: [
        CarinaFabAction(icon: Icons.add, label: 'Add', onPressed: () {}),
      ],
    ),
  );
}

void main() {
  tearDown(() {
    CarinaToastController.instance.value = 0;
    CarinaBottomDock.instance.value = 0;
  });

  Widget screen({bool docked = false, bool emptyState = false}) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: CarinaToastBody(
        child: Column(
          children: [
            Expanded(
              child: emptyState
                  ? CarinaEmptyState(
                      title: 'Nothing yet',
                      description: 'Add something to get started.',
                      actions: [
                        CarinaEmptyStateAction(
                          icon: Icons.folder_open,
                          label: 'From Files',
                          subtitle: 'Already on your phone',
                          onTap: () {},
                        ),
                      ],
                    )
                  : const SizedBox.expand(),
            ),
            Builder(
              builder: (ctx) => TextButton(
                onPressed: () {
                  CarinaToast.show(
                    ctx,
                    message: 'First',
                    duration: const Duration(seconds: 5),
                  );
                  CarinaToast.show(
                    ctx,
                    message: 'Second',
                    duration: const Duration(seconds: 5),
                  );
                },
                child: const Text('show'),
              ),
            ),
            Builder(
              builder: (ctx) => TextButton(
                onPressed: () {
                  final box = ctx.findRenderObject()! as RenderBox;
                  CarinaFilterMenu.show(
                    context: ctx,
                    buttonPosition: box.localToGlobal(Offset.zero) & box.size,
                    children: [
                      Builder(
                        builder: (cardCtx) => TextButton(
                          onPressed: () => CarinaToast.show(
                            cardCtx,
                            message: 'From the menu',
                            onTap: () {},
                            duration: const Duration(seconds: 5),
                          ),
                          child: const Text('Report'),
                        ),
                      ),
                    ],
                  );
                },
                child: const Text('Open filter'),
              ),
            ),
            if (docked) const _DockedBar(height: 66),
          ],
        ),
      ),
      floatingActionButton: const _LiftedFab(),
    ),
  );

  /// The toast card — the only [Material] above the message text.
  Finder card(String message) => find
      .ancestor(of: find.text(message), matching: find.byType(Material))
      .first;

  double paddingUnder(WidgetTester tester, Finder host) => tester
      .widget<AnimatedPadding>(
        find.descendant(of: host, matching: find.byType(AnimatedPadding)).first,
      )
      .padding
      .resolve(TextDirection.ltr)
      .bottom;

  Future<void> fireTwo(WidgetTester tester) async {
    await tester.tap(find.text('show'));
    await tester.pump(); // the cards build and measure themselves
    // The reservation starts animating on the frame after the measurement,
    // so settle rather than jumping the clock once.
    await tester.pumpAndSettle();
  }

  Future<void> drain(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
  }

  testWidgets('two toasts lift the body and the FAB by the same amount', (
    tester,
  ) async {
    await tester.pumpWidget(screen());
    expect(paddingUnder(tester, find.byType(CarinaToastBody)), 0);

    await fireTwo(tester);

    final reserved = CarinaToastController.instance.value;
    expect(reserved, greaterThan(0));
    expect(paddingUnder(tester, find.byType(CarinaToastBody)), reserved);
    expect(paddingUnder(tester, find.byType(_LiftedFab)), reserved);

    // Neither card may land under the button it is clearing.
    final fab = tester.getRect(find.byType(CarinaFab));
    expect(fab.overlaps(tester.getRect(card('First'))), isFalse);
    expect(fab.overlaps(tester.getRect(card('Second'))), isFalse);

    await drain(tester);
  });

  testWidgets('a docked bar lifts the toast by the larger of bar and inset', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(screen(docked: true));
    await tester.pump(); // the dock's value, published from initState
    expect(CarinaBottomDock.instance.value, 66);

    await fireTwo(tester);

    // 66, never 66 + 34: the bar's published height already spans the inset
    // it paints through.
    final window = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(
      window.height - tester.getBottomLeft(card('First')).dy,
      66 + CarinaSpacing.lg,
    );

    await drain(tester);
  });

  testWidgets('unmounting the bar drops the live toast back down', (
    tester,
  ) async {
    await tester.pumpWidget(screen(docked: true));
    await tester.pump();
    await fireTwo(tester);
    final docked = tester.getBottomLeft(card('First')).dy;

    // The bar publishes its zero from `dispose`, mid-unmount.
    await tester.pumpWidget(screen());
    await tester.pump();

    expect(tester.getBottomLeft(card('First')).dy - docked, 66);
    expect(tester.takeException(), isNull);

    await drain(tester);
  });

  testWidgets('a toast fired from inside a filter menu lands above it', (
    tester,
  ) async {
    await tester.pumpWidget(screen(emptyState: true));
    expect(find.text('Nothing yet'), findsOneWidget);
    expect(find.text('From Files'), findsOneWidget);

    await tester.tap(find.text('Open filter'));
    await tester.pumpAndSettle();
    expect(find.byType(CarinaFilterMenu), findsOneWidget);

    await tester.tap(find.text('Report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('From the menu'), findsOneWidget);
    // The card is a route; the toast is an overlay entry above every route,
    // so the tap reaches the toast rather than the route's barrier.
    await tester.tap(find.text('From the menu'));
    await tester.pump();

    expect(find.byType(CarinaFilterMenu), findsOneWidget);

    await drain(tester);
  });
}
