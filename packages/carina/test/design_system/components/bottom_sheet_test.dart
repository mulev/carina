import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: child),
  );

  group('CarinaBottomSheet widget', () {
    testWidgets('renders title', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Test Title',
            content: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('Test Title'), findsOneWidget);
    });

    testWidgets('renders content', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Title',
            content: const Text('sheet content'),
          ),
        ),
      );

      expect(find.text('sheet content'), findsOneWidget);
    });

    testWidgets(
      'ListTile content paints on a Material ancestor (no Flutter 3.44+ assertion)',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            CarinaBottomSheet(
              title: 'Title',
              content: ListTile(title: const Text('tile'), onTap: () {}),
            ),
          ),
        );

        // The sheet surface is a Material, so a ListTile placed directly in the
        // content has a Material ancestor with no intervening colored
        // DecoratedBox. Flutter 3.44 asserts otherwise.
        expect(tester.takeException(), isNull);
        expect(find.byType(ListTile), findsOneWidget);
      },
    );

    testWidgets('renders trailing widget when provided', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Title',
            content: const SizedBox.shrink(),
            trailing: const Text('Done'),
          ),
        ),
      );

      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('renders nothing for trailing when omitted', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(title: 'Title', content: const SizedBox.shrink()),
        ),
      );

      // Only the title text should be visible — no extra text widgets
      expect(find.text('Title'), findsOneWidget);
    });

    testWidgets('renders footer when provided', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Title',
            content: const SizedBox.shrink(),
            footer: const Text('footer action'),
          ),
        ),
      );

      expect(find.text('footer action'), findsOneWidget);
    });

    testWidgets('renders no footer when omitted', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(title: 'Title', content: const SizedBox.shrink()),
        ),
      );

      expect(find.text('footer action'), findsNothing);
    });

    testWidgets('tapping trailing widget fires its callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Title',
            content: const SizedBox.shrink(),
            trailing: TextButton(
              onPressed: () => tapped = true,
              child: const Text('Done'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Done'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('renders titleWidget when provided', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            titleWidget: const Text('Custom Widget Title'),
            content: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('Custom Widget Title'), findsOneWidget);
    });

    testWidgets(
      'titleWidget takes precedence over title string when both provided',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            CarinaBottomSheet(
              title: 'String Title',
              titleWidget: const Text('Widget Title'),
              content: const SizedBox.shrink(),
            ),
          ),
        );

        expect(find.text('Widget Title'), findsOneWidget);
        expect(find.text('String Title'), findsNothing);
      },
    );

    testWidgets('title string renders correctly when titleWidget is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(
            title: 'Regression Title',
            content: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('Regression Title'), findsOneWidget);
    });

    testWidgets('header row enforces minimum height of 44pt', (tester) async {
      await tester.pumpWidget(
        wrap(
          CarinaBottomSheet(title: 'Short', content: const SizedBox.shrink()),
        ),
      );

      // The ConstrainedBox wraps the header Row inside the Padding.
      // Find the one whose constraint matches our 44pt minimum.
      final boxes = tester.widgetList<ConstrainedBox>(
        find.byType(ConstrainedBox),
      );
      final headerBox = boxes.where(
        (b) => b.constraints.minHeight == CarinaSpacing.minTouchTarget,
      );
      expect(headerBox, hasLength(1));
    });
  });
}
