// What every chrome suite mounts its widget in: carina's theme, a stated
// window, and nothing else. Not a test.
//
// The donor's widget harnesses booted a service locator, a download manager
// and a repository; carina's chrome takes every collaborator as a parameter,
// so a harness only has to put a themed app around one widget.
import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:carina/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

import '../helpers/donor_item_kinds.dart';
import '../helpers/pinned_window.dart';
import 'catalog_feed_builders.dart';

/// The window a single-column case states.
const Size phoneWindow = Size(390, 844);

/// A window wide enough for the rail but not for the pane.
const Size railWindow = Size(900, 800);

/// A window wide enough for the rail and the pane.
const Size paneWindow = Size(1400, 900);

/// Pumps [child] under carina's theme in a window of [size].
///
/// No localization delegates by default: `test/flutter_test_config.dart` pins
/// the locale to English and carina falls back to its English strings, so a
/// case asserts the words a reader sees without registering anything —
/// language names included, which fall back to the catalog's own English
/// table. A case that wants the device's localized names hands the
/// `LocaleNames` delegate over in [delegates].
Future<void> pumpChrome(
  WidgetTester tester,
  Widget child, {
  Size size = phoneWindow,
  TextScaler textScaler = TextScaler.noScaling,
  TargetPlatform? platform,
  List<LocalizationsDelegate<dynamic>> delegates = const [],
}) async {
  pinWindow(size);
  await tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light().copyWith(platform: platform),
      localizationsDelegates: delegates,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(size: size, textScaler: textScaler),
          child: child,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// One acquisition answer for every row, with the callbacks a case records.
CatalogRowAcquisition acquisitionOf({
  CatalogAcquisitionStatus status = const CatalogAcquisitionStatus(),
  void Function(CatalogEntry entry)? onRetry,
  void Function(CatalogEntry entry)? onDismiss,
  void Function(CatalogEntry entry)? onCancel,
}) => CatalogRowAcquisition(
  statusOf: (_) => status,
  onRetry: onRetry,
  onDismiss: onDismiss,
  onCancel: onCancel,
  retryTooltip: 'Try again',
  cancelLabel: 'Cancel',
);

/// A transfer in flight at [progress].
CatalogAcquisitionStatus acquiring(double progress, {bool canCancel = false}) =>
    CatalogAcquisitionStatus(
      isAcquiring: true,
      progress: progress,
      canCancel: canCancel,
    );

/// A transfer that failed.
const acquireFailed = CatalogAcquisitionStatus(failed: true);

/// A session's controllers over a lookup that answers [matches].
CatalogBrowseControllers controllersFor({
  Map<String, OwnedItemMatch> matches = const {},
}) {
  final lookup = FakeOwnedItemLookup()..matches.addAll(matches);
  return CatalogBrowseControllers(ownedItemLookup: lookup.call);
}

/// The collection's own answer for [entry], as a match a lookup returns.
OwnedItemMatch ownedMatch(String id, {String title = 'An item'}) =>
    OwnedItemMatch(
      item: FakeOwnedItem(id: id, title: title, kind: epubKind),
      score: 1,
    );

/// Everything a browsing session needs, with the app's words stubbed.
CatalogBrowseSpec browseSpec({
  required CatalogSource source,
  required CatalogBrowseControllers controllers,
  String initialUrl = 'https://source.test/front',
  String initialTitle = 'A saved source',
  CatalogSession? session,
  CatalogRowAcquisition? acquisition,
  Future<bool> Function(BuildContext context)? canAcquire,
  Future<void> Function(CatalogEntry entry, CatalogLink link)? onAcquire,
  Future<void> Function(CarinaItem item)? onOpenOwned,
  CatalogEntryPredicate holdsItem = entryOffersAcquisition,
  CatalogPreferredLink? preferredLink,
  String? ownedLabel = 'In your collection',
  CatalogCapMarkOf? capMarkOf,
  Listenable? capListenable,
}) => CatalogBrowseSpec(
  source: source,
  initialUrl: initialUrl,
  initialTitle: initialTitle,
  session: session ?? CatalogSession(),
  controllers: controllers,
  kinds: fablumKinds,
  kindsOf: donorKindsOf,
  holdsItem: holdsItem,
  labelOf: (link) => link.type ?? 'File',
  acquireLabel: 'Add to collection',
  openLabel: 'Open',
  ownedLabel: ownedLabel,
  capMarkOf: capMarkOf,
  capListenable: capListenable,
  acquisition: acquisition,
  canAcquire: canAcquire,
  onAcquire: onAcquire,
  onOpenOwned: onOpenOwned,
  preferredLink: preferredLink,
);

/// A launcher that records what it was asked to open and opens nothing.
///
/// Every chrome that can leave the app takes one of these, so no suite reaches
/// the platform channel.
class RecordingLauncher {
  /// Every address handed to the platform, in order.
  final List<Uri> opened = [];

  /// The launcher itself, matching `ExternalUrlLaunch`.
  Future<bool> call(
    Uri url, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) async {
    opened.add(url);
    return true;
  }
}

/// Carina's English strings, read off a pumped context.
///
/// A grammar case asserts the sentence a reader sees, and the only supported
/// way to that table is a context under a themed app — which is also what
/// keeps every suite importing through the barrels.
Future<CarinaLocalizations> englishStrings(WidgetTester tester) async {
  late CarinaLocalizations strings;
  await pumpChrome(
    tester,
    Builder(
      builder: (context) {
        strings = context.carinaL10n;
        return const SizedBox();
      },
    ),
  );
  return strings;
}
