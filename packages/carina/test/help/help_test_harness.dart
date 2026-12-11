// Ported from fablum's `test/features/help/help_sheet_test_harness.dart`.
// `AppLocalizations.delegate` becomes `CarinaLocalizations.localizationsDelegates`,
// and the donor's `FakeUrlLauncher` is gone: carina launches nothing, so a
// fake launcher would have nothing to intercept. What the donor hard-coded in
// the widget — feedback composer, legal rows, FAQ copy — is the fixture below.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:carina/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Label of the action row [sampleHelpContent] puts in its last section.
const sampleActionLabel = 'Privacy Policy';

/// Label of the link hanging off the sample FAQ's offline entry.
const sampleLinkLabel = 'Open settings';

/// The categories the sample FAQ groups into, in render order.
const sampleCategories = ['Library', 'Reader'];

/// A fixture standing in for an app's own help content: a custom row, a FAQ
/// row, an action row, and six entries across two categories plus one
/// uncategorised.
HelpContent sampleHelpContent({
  VoidCallback? onAction,
  VoidCallback? onFollowLink,
}) => HelpContent(
  sections: [
    const HelpSection(
      title: 'Feedback',
      rows: [HelpCustomRow(child: Text('Feedback composer'))],
    ),
    const HelpSection(rows: [HelpFaqRow()]),
    HelpSection(
      title: 'Legal',
      rows: [
        HelpActionRow(
          icon: Icons.privacy_tip_outlined,
          label: sampleActionLabel,
          onTap: onAction ?? () {},
        ),
      ],
    ),
  ],
  faq: [
    const HelpFaqEntry(
      question: 'How do I add an item?',
      answer: 'Tap the + button in the top-right corner.',
      category: 'Library',
    ),
    const HelpFaqEntry(
      question: 'Which formats are supported?',
      answer: 'Anything the app registered a reader for.',
      category: 'Library',
    ),
    const HelpFaqEntry(
      question: 'How do I turn a page?',
      answer: 'Swipe, or tap the edge of the screen.',
      category: 'Reader',
    ),
    const HelpFaqEntry(
      question: 'Can I change the font?',
      answer: 'Open the reader settings and pick another face.',
      category: 'Reader',
    ),
    const HelpFaqEntry(
      question: 'Where did my progress go?',
      answer: 'Progress is saved on every page turn.',
      category: 'Reader',
    ),
    HelpFaqEntry(
      question: 'Does it work offline?',
      answer: 'Everything already downloaded works with no connection.',
      link: HelpFaqLink(
        label: sampleLinkLabel,
        onFollow: onFollowLink ?? () {},
      ),
    ),
  ],
);

/// Pumps [child] under a carina theme with carina's own localizations, which
/// is what the help widgets read their five structural strings from.
///
/// [viewPadding] lands in the tree as `MediaQuery.padding`, so a test can
/// assert what the hub reserves for the system inset.
Future<void> pumpHelpView(
  WidgetTester tester,
  Widget child, {
  EdgeInsets viewPadding = EdgeInsets.zero,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      localizationsDelegates: CarinaLocalizations.localizationsDelegates,
      supportedLocales: CarinaLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(padding: viewPadding, viewPadding: viewPadding),
        child: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Identifies the feedback field [helpWithComposer] renders.
const composerFieldKey = Key('composer');

/// Help content shaped like an app's: a composer bound to the controller the
/// sheet hands the builder, and a FAQ row behind it.
///
/// Takes the sheet's own [feedback] controller, which is what makes it a
/// fixture for the sheet's lifetime rules — a field with a controller of its
/// own would prove nothing about who owns the draft.
HelpContent helpWithComposer(
  BuildContext context,
  TextEditingController feedback,
) => HelpContent(
  sections: [
    HelpSection(
      title: 'Feedback',
      rows: [
        HelpCustomRow(
          child: TextField(key: composerFieldKey, controller: feedback),
        ),
      ],
    ),
    const HelpSection(rows: [HelpFaqRow()]),
  ],
  faq: const [HelpFaqEntry(question: 'Does it work offline?', answer: 'Yes.')],
);

/// Builds a host app whose single button opens the help sheet over [content],
/// rebuilding it whenever [refreshOn] notifies.
///
/// [contentBuilder] replaces [content] for a test that needs the sheet's own
/// feedback controller, such as [helpWithComposer].
Widget buildHelpTestApp({
  HelpContent? content,
  HelpContent Function(BuildContext context, TextEditingController feedback)?
  contentBuilder,
  Listenable? refreshOn,
  EdgeInsets viewPadding = EdgeInsets.zero,
}) => MaterialApp(
  theme: CarinaTheme.light(),
  localizationsDelegates: CarinaLocalizations.localizationsDelegates,
  supportedLocales: CarinaLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: viewPadding, viewPadding: viewPadding),
    child: child!,
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: ElevatedButton(
        onPressed: () => HelpSheet.show(
          context,
          contentBuilder:
              contentBuilder ?? (_, _) => content ?? sampleHelpContent(),
          refreshOn: refreshOn,
        ),
        child: const Text('Open Help'),
      ),
    ),
  ),
);

/// Pumps [buildHelpTestApp] and opens the sheet.
Future<void> openHelpSheet(
  WidgetTester tester, {
  HelpContent? content,
  HelpContent Function(BuildContext context, TextEditingController feedback)?
  contentBuilder,
  EdgeInsets viewPadding = EdgeInsets.zero,
}) async {
  await tester.pumpWidget(
    buildHelpTestApp(
      content: content,
      contentBuilder: contentBuilder,
      viewPadding: viewPadding,
    ),
  );
  await tester.tap(find.text('Open Help'));
  await tester.pumpAndSettle();
}

/// Opens the sheet and taps through to the FAQ view.
Future<void> navigateToFaq(WidgetTester tester, {HelpContent? content}) async {
  await openHelpSheet(tester, content: content);
  await tester.tap(find.byKey(HelpHubView.faqRowKey));
  await tester.pumpAndSettle();
}
