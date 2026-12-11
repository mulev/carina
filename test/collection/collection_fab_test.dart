// Ported from fablum's `test/features/home/widgets/library_fab_test.dart` (3
// cases) and `library_add_actions_test.dart` (2 of 3 — the offline-gating and
// per-row-callback cases). The third asserts fablum's own three labels and
// stays in fablum, where those words live.
import 'dart:async';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CollectionFab', () {
    var files = 0;
    var url = 0;
    var catalogs = 0;

    setUp(() {
      files = 0;
      url = 0;
      catalogs = 0;
    });

    List<CollectionAddAction> actions() => [
      CollectionAddAction(
        icon: Icons.folder_open,
        label: 'From Files',
        onInvoke: () => files++,
        subtitle: 'Pick a file you already have',
      ),
      CollectionAddAction(
        icon: Icons.link,
        label: 'Download from URL',
        onInvoke: () => url++,
        subtitle: 'Paste a direct link',
        requiresNetwork: true,
      ),
      CollectionAddAction(
        icon: Icons.rss_feed,
        label: 'Catalogs',
        onInvoke: () => catalogs++,
        subtitle: 'Browse a remote shelf',
        requiresNetwork: true,
      ),
    ];

    Future<void> pumpFab(
      WidgetTester tester, {
      required Stream<bool> online,
      bool initialIsOnline = true,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: const SizedBox.shrink(),
          floatingActionButton: CollectionFab(
            actions: actions(),
            onlineStream: online,
            initialIsOnline: initialIsOnline,
          ),
        ),
      ),
    );

    Future<void> expand(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    testWidgets('starts collapsed — no row opens itself on first build', (
      tester,
    ) async {
      await pumpFab(tester, online: Stream<bool>.value(true));
      await tester.pumpAndSettle();

      // The rows are laid out behind the closed button but must not be
      // reachable: the retired tour forced the speed dial open for the user.
      await tester.tap(find.text('From Files'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(files, 0);

      await expand(tester);
      await tester.tap(find.text('From Files'));
      await tester.pumpAndSettle();
      expect(files, 1);
    });

    testWidgets('shows the whole action set while online', (tester) async {
      await pumpFab(tester, online: Stream<bool>.value(true));
      await expand(tester);

      expect(find.text('From Files'), findsOneWidget);
      expect(find.text('Download from URL'), findsOneWidget);
      expect(find.text('Catalogs'), findsOneWidget);
      expect(find.text('Offline mode'), findsNothing);
    });

    testWidgets('appends the offline warning when the stream goes down', (
      tester,
    ) async {
      final online = StreamController<bool>.broadcast();
      addTearDown(online.close);

      await pumpFab(tester, online: online.stream);
      await expand(tester);

      online.add(false);
      await tester.pumpAndSettle();

      expect(find.text('Offline mode'), findsOneWidget);
    });

    testWidgets('disables the network-gated rows while offline', (
      tester,
    ) async {
      await pumpFab(
        tester,
        online: const Stream<bool>.empty(),
        initialIsOnline: false,
      );
      await expand(tester);

      final fab = tester.widget<CarinaFab>(find.byType(CarinaFab));

      expect(fab.actions!.take(3).map((action) => action.onPressed != null), [
        true,
        false,
        false,
      ]);
    });

    testWidgets('each row invokes its own callback', (tester) async {
      await pumpFab(tester, online: Stream<bool>.value(true));
      await expand(tester);

      await tester.tap(find.text('Download from URL'));
      await tester.pumpAndSettle();
      expect([files, url, catalogs], [0, 1, 0]);

      await expand(tester);
      await tester.tap(find.text('From Files'));
      await tester.pumpAndSettle();
      await expand(tester);
      await tester.tap(find.text('Catalogs'));
      await tester.pumpAndSettle();

      expect([files, url, catalogs], [1, 1, 1]);
    });

    // No donor case, but the donor's own FAB did this: it is the whole reason
    // the screen-level wrapper exists. See
    // docs/03-design-system/bottom-edge-contract.md.
    testWidgets('lifts itself clear of the live toast stack', (tester) async {
      await pumpFab(tester, online: Stream<bool>.value(true));
      await tester.pumpAndSettle();
      final resting = tester.getTopLeft(find.byType(CarinaFab)).dy;

      CarinaToastController.instance.value = 80;
      addTearDown(() => CarinaToastController.instance.value = 0);
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.byType(CarinaFab)).dy, resting - 80);
    });
  });
}
