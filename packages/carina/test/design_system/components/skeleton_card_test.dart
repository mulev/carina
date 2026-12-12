import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The cell a grid hands a placeholder: a 160dp tile is 239dp of cover plus
  // the strip it reserves (chip row + title + author).
  Future<void> pumpCard(WidgetTester tester, CarinaSkeletonCard card) =>
      tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Scaffold(
            body: SizedBox(width: 160, height: 320, child: Center(child: card)),
          ),
        ),
      );

  CarinaSkeletonCard card({
    double? progress,
    bool failed = false,
    VoidCallback? onRetry,
    VoidCallback? onDismiss,
    VoidCallback? onCancelDownload,
  }) => CarinaSkeletonCard(
    coverAspectRatio: 0.67,
    loadingLabel: 'Loading…',
    retryLabel: 'Retry',
    retrySemanticLabel: 'Download failed. Tap to retry.',
    cancelLabel: 'Cancel',
    progress: progress,
    failed: failed,
    onRetry: onRetry,
    onDismiss: onDismiss,
    onCancelDownload: onCancelDownload,
  );

  group('CarinaSkeletonCard', () {
    testWidgets('shows determinate progress and a percentage above zero', (
      tester,
    ) async {
      await pumpCard(tester, card(progress: 0.42));

      expect(
        tester
            .widgetList<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .any((indicator) => indicator.value == 0.42),
        isTrue,
      );
      expect(find.text('42%'), findsOneWidget);
    });

    testWidgets('shows no percentage at zero progress', (tester) async {
      await pumpCard(tester, card(progress: 0));

      expect(
        tester
            .widgetList<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .any((indicator) => indicator.value == null),
        isTrue,
      );
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('failed renders a destructive ring with retry and dismiss', (
      tester,
    ) async {
      await pumpCard(
        tester,
        card(failed: true, progress: 0.6, onRetry: () {}, onDismiss: () {}),
      );

      final ring = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(ring.value, 0.6);
      expect(ring.color, CarinaColorScheme.light.destructive);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    });

    testWidgets('failed retry and dismiss taps fire their callbacks', (
      tester,
    ) async {
      var retried = false;
      var dismissed = false;
      await pumpCard(
        tester,
        card(
          failed: true,
          progress: 0.6,
          onRetry: () => retried = true,
          onDismiss: () => dismissed = true,
        ),
      );

      await tester.tap(find.byIcon(Icons.refresh_rounded));
      expect(retried, isTrue);
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(dismissed, isTrue);
    });

    testWidgets('the failed cover carries the caller retry semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpCard(
        tester,
        card(failed: true, progress: 0.6, onRetry: () {}, onDismiss: () {}),
      );

      expect(find.bySemanticsLabel(RegExp('Download failed')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Cancel')), findsOneWidget);
      expect(find.bySemanticsLabel('Loading…'), findsNothing);
      handle.dispose();
    });

    testWidgets('downloading with a cancel callback shows a labelled cancel', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var cancelled = false;
      await pumpCard(
        tester,
        card(progress: 0.5, onCancelDownload: () => cancelled = true),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Cancel')), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cancelled, isTrue);
      handle.dispose();
    });

    testWidgets('downloading without a cancel callback shows no cancel', (
      tester,
    ) async {
      await pumpCard(tester, card(progress: 0.5));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
    });

    testWidgets('showSpinner false leaves the cover empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: const Scaffold(
            body: SizedBox(
              width: 160,
              height: 320,
              child: CarinaSkeletonCard(
                coverAspectRatio: 0.67,
                loadingLabel: 'Loading…',
                showSpinner: false,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('the plain state announces the caller loading label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpCard(tester, card());

      expect(find.bySemanticsLabel('Loading…'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('reserves the chip strip at the height a real chip takes', (
      tester,
    ) async {
      await pumpCard(tester, card());

      final strip = tester.widgetList<SizedBox>(
        find.descendant(
          of: find.byType(CarinaSkeletonCard),
          matching: find.byType(SizedBox),
        ),
      );
      expect(
        strip.any(
          (box) =>
              box.height ==
              CarinaSpacing.sm + CarinaChip.heightFor(TextScaler.noScaling),
        ),
        isTrue,
      );
    });
  });
}
