import '../items/item_kind.dart';
import '../items/item_kind_registry.dart';
import 'catalog_browse_controllers.dart';
import 'catalog_capabilities.dart';
import 'catalog_entry.dart';
import 'catalog_filter_answers.dart';
import 'catalog_filter_offer.dart';
import 'catalog_front_page_controller.dart';
import 'catalog_levels.dart';
import 'catalog_status_line.dart';

/// The two filter questions on one open source: what may be asked of it, what
/// the reader answered, and what follows from that.
///
/// The answers live here and not in a widget's state because the pills move
/// between two places on the way through a source — the front page's own slot
/// and the row above a narrowed list — and state in either of them would be
/// thrown away with the widget that held it. They live for the visit and
/// nothing writes them to disk; the session is where a reopen reads them back
/// from.
class CatalogFilterSlot {
  /// Reads [levels] and [frontPage] for one open source.
  ///
  /// A host that hands in its own controllers hands in their answers with
  /// them, so the pills and the address can never disagree. [kinds] is the
  /// app's registry and [kindsOf] what a row declares itself to be — the two
  /// questions carina never answers itself.
  CatalogFilterSlot(
    this.levels,
    this.frontPage, {
    required this.kinds,
    required this.kindsOf,
  }) : _answers = CatalogFilterAnswers.unanswered
           .withLanguage(levels.controllers.language.languageCode)
           .withKind(levels.controllers.kind.selected);

  /// The levels this slot narrows.
  final CatalogLevels levels;

  /// The front page whose record and rows the offer is read from.
  final CatalogFrontPageController frontPage;

  /// The kinds the app declares.
  final ItemKindRegistry kinds;

  /// What a row declares itself to be.
  final CatalogEntryKinds kindsOf;

  /// What the reader has answered, and which answer narrowed last. Changed
  /// only by [_apply], so the one place the pair is written into the session
  /// cannot be missed by a path somebody adds later.
  CatalogFilterAnswers _answers;

  CatalogCapabilities? _record;
  List<CatalogEntry>? _rows;
  CatalogFilterOffer? _offer;

  /// The session's controllers, which the levels already hold: the answers are
  /// written through to them, because the address composer and the list read
  /// them there.
  CatalogBrowseControllers get controllers => levels.controllers;

  /// What the reader answered.
  CatalogFilterAnswers get answers => _answers;

  /// The rows the offer is derived from: the ones on screen.
  List<CatalogEntry> get entries =>
      (levels.onFrontPage ? frontPage.items?.entries : levels.feed?.entries) ??
      const [];

  /// This source's offer over the rows on screen, rebuilt when either of them
  /// changes and not on a bare rebuild. Null until the record is read.
  CatalogFilterOffer? get offer {
    final record = frontPage.capabilities;
    if (record == null) return null;
    final rows = entries;
    if (!identical(record, _record) || !identical(rows, _rows)) {
      _record = record;
      _rows = rows;
      _offer = CatalogFilterOffer.from(
        capabilities: record,
        entries: rows,
        kinds: kinds,
        kindsOf: kindsOf,
      );
    }
    return _offer;
  }

  /// True where this source answers neither question, which is the one line
  /// that says so. False while the record is still being read: a source is
  /// never told it has nothing to narrow before it has been asked.
  bool get nothingToNarrow {
    final current = offer;
    return current != null &&
        !current.drawsLanguagePill &&
        !current.drawsKindPill;
  }

  /// The kind the app has to narrow by itself, or null where the source
  /// answered the kind question through its own query token.
  ///
  /// Per kind, not per source: a source may answer for one kind and have no
  /// token for another, so one is narrowed by the source and the other by the
  /// app on the very same source.
  ItemKind? get appNarrowedKind {
    final kind = _answers.kind;
    if (kind == null) return null;
    final current = offer;
    return current != null && current.mechanismForKind(kind).isSource
        ? null
        : kind;
  }

  /// The rows this screen shows: the source's own, minus the ones the app is
  /// the one narrowing away.
  ///
  /// A row that declares no kind at all stays. On a source whose files live on
  /// pages of their own that is every row, and dropping them would empty the
  /// list on the strength of a guess.
  List<CatalogEntry> get shownEntries {
    final kind = appNarrowedKind;
    if (kind == null) return entries;
    return [
      for (final entry in entries)
        if (_declares(entry, kind)) entry,
    ];
  }

  bool _declares(CatalogEntry entry, ItemKind kind) {
    final declared = kindsOf(entry);
    return declared.isEmpty || declared.contains(kind.id);
  }

  /// True for the screen a source gives when it holds each of the two things
  /// that were asked for and nothing that is both.
  ///
  /// A search that found nothing is the source's answer about the query, not
  /// about the pills, so that screen keeps its own sentence.
  bool get showsEmptyBoth {
    final feed = levels.feed;
    return _answers.bothAnswered &&
        feed != null &&
        !levels.isLoading &&
        levels.error == null &&
        !controllers.search.hasActiveSearch &&
        (feed.saysNothingFound(holdsItem: frontPage.holdsItem) ||
            shownEntries.isEmpty);
  }

  /// What the line above a narrowed list says: the source's own half where the
  /// source answered, and how much of this screen is left where the app did.
  /// Null where nobody narrowed anything, and on the front page, which has a
  /// line of its own.
  ///
  /// [languageName] is the answered language in the reader's own words,
  /// resolved by the surface — carina's grammar here is about who narrowed,
  /// never about how a language is spelled.
  CatalogStatusLineSpec? line({String? languageName}) {
    final current = offer;
    final code = _answers.languageCode;
    if (current == null ||
        levels.onFrontPage ||
        levels.depth > 1 ||
        (code == null && _answers.kind == null)) {
      return null;
    }
    final bySource = code != null && current.languageMechanism.isSource;
    final narrowed = appNarrowedKind != null;
    final title = frontPage.sourceTitle;
    return CatalogStatusLineSpec(
      kind: CatalogListKind.crumb,
      subject: title,
      sourceName: title,
      sourceLanguage: bySource ? languageName : null,
      // The same predicate the list itself filters by, so the count on the
      // line and the rows under it can never disagree.
      shownCount: narrowed ? shownEntries.length : null,
      totalCount: narrowed ? entries.length : null,
    );
  }

  /// Answers the language question, or drops the answer when [code] is null.
  void answerLanguage(String? code) => _apply(_answers.withLanguage(code));

  /// Answers the kind question, or drops the answer when [kind] is null.
  void answerKind(ItemKind? kind) => _apply(_answers.withKind(kind));

  /// Puts a restored answer on the screen, once the front page has arrived.
  ///
  /// The answers come back into the controllers when the levels are built, but
  /// only a restored *level* re-asks the source with them composed in. A
  /// source left at its front page has no such level, and the front-page
  /// controller composes nothing — so without this the pill reads an answer
  /// over every item the source holds. The route is the one [_apply] takes for
  /// the very same answer given by hand, so a restored screen and an answered
  /// one are the same screen.
  ///
  /// Only for a place this process remembered: an answer a host handed in with
  /// its own controller narrowed nothing yet. A record that never arrived is a
  /// source that was never asked, so there is nothing to narrow.
  void applyRestoredAnswers() {
    if (levels.restoredPlace &&
        levels.onFrontPage &&
        offer != null &&
        _answers.lastNarrowed != CatalogFilterNarrowing.none) {
      _apply(_answers);
    }
  }

  /// The one place an answer changes: both controllers are written through it,
  /// and the list the reader is looking at is asked again.
  ///
  /// On the front page that list is the items under the ways in, so the way in
  /// they came from is the address narrowed — asking the root instead would
  /// put a query token on a list of ways in, which answers nothing. Dropping
  /// the last answer there puts the source's own front page back, which is
  /// what no narrowing looks like and costs no request.
  void _apply(CatalogFilterAnswers next) {
    _answers = next;
    controllers.language.setLanguage(next.languageCode);
    controllers.kind.setKind(next.kind);
    final nothingAnswered = next.lastNarrowed == CatalogFilterNarrowing.none;
    if (nothingAnswered && levels.depth == 1) {
      levels.returnToFrontPage();
    } else if (levels.onFrontPage) {
      levels.load(frontPage.primaryWayInUrl ?? levels.crumbs.first.url);
    } else {
      levels.reloadLast();
    }
  }
}
