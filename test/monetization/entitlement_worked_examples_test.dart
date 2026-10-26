// The phase's acceptance proof: both donors' gates, expressed app-side over
// carina's one contract.
//
// fablum gates by item count — `UnlockService.freeBookLimit = 5`, `canAddBooks`
// and a `SELECT COUNT(*) FROM books`. komiro gates by format —
// `FeatureGate._freeFormats = {'epub', 'pdf'}`. Neither number nor set appears
// anywhere in `lib/src/monetization/`: both live here, in the app half, and the
// facet only ever asks `allows`. The six komiro cases are the donor tag's
// `feature_gate_test.dart` with `ItemKind` in place of `SupportedFormat`.
import 'package:carina/monetization.dart';
import 'package:carina/items.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/donor_item_kinds.dart';

/// fablum's rule, in fablum: a free user adds five items, then pays.
class BookQuotaEntitlement extends ChangeNotifier implements CarinaEntitlement {
  /// Counts against [_stored]'s flag, starting from [lifetimeCount].
  BookQuotaEntitlement(this._stored, {int lifetimeCount = 0})
    : _lifetimeCount = lifetimeCount {
    _stored.addListener(notifyListeners);
  }

  /// fablum's number, in fablum.
  static const freeBookLimit = 5;

  final StoredEntitlement _stored;

  int _lifetimeCount;

  @override
  bool get isEntitled => _stored.isEntitled;

  @override
  bool allows({Object? subject, int quantity = 1}) =>
      isEntitled || _lifetimeCount + quantity <= freeBookLimit;

  @override
  Future<void> grant() => _stored.grant();

  /// What the donor's `BookLimitCounter` read. Carina ships no such widget.
  int get remainingSlots => isEntitled
      ? -1
      : (freeBookLimit - _lifetimeCount).clamp(0, freeBookLimit);

  /// Records items the app just added.
  void add(int count) {
    _lifetimeCount += count;
    notifyListeners();
  }

  @override
  void dispose() {
    _stored.removeListener(notifyListeners);
    super.dispose();
  }
}

/// komiro's rule, in komiro: two kinds are free, the rest are paid.
class FreeKindEntitlement extends ChangeNotifier implements CarinaEntitlement {
  /// Lets [_freeKinds] through, and everything else once [_stored] is granted.
  FreeKindEntitlement(this._stored, this._freeKinds) {
    _stored.addListener(notifyListeners);
  }

  final StoredEntitlement _stored;
  final Set<ItemKind> _freeKinds;

  @override
  bool get isEntitled => _stored.isEntitled;

  @override
  bool allows({Object? subject, int quantity = 1}) =>
      isEntitled || _freeKinds.contains(subject);

  @override
  Future<void> grant() => _stored.grant();

  @override
  void dispose() {
    _stored.removeListener(notifyListeners);
    super.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group("fablum's count rule over CarinaEntitlement", () {
    test('a free user may add up to the fifth item', () {
      final entitlement = BookQuotaEntitlement(
        StoredEntitlement(),
        lifetimeCount: 4,
      );

      expect(entitlement.allows(), isTrue);
      expect(entitlement.remainingSlots, 1);
    });

    test('a free user may not add the sixth', () {
      final entitlement = BookQuotaEntitlement(
        StoredEntitlement(),
        lifetimeCount: 5,
      );

      expect(entitlement.allows(), isFalse);
      expect(entitlement.remainingSlots, 0);
    });

    test('a batch that fits is allowed, one that does not is not', () {
      final entitlement = BookQuotaEntitlement(
        StoredEntitlement(),
        lifetimeCount: 2,
      );

      expect(entitlement.allows(quantity: 3), isTrue);
      expect(entitlement.allows(quantity: 4), isFalse);
    });

    test('a paid user may add any quantity', () async {
      final entitlement = BookQuotaEntitlement(
        StoredEntitlement(),
        lifetimeCount: 5,
      );

      await entitlement.grant();

      expect(entitlement.allows(quantity: 100), isTrue);
      expect(entitlement.remainingSlots, -1);
    });

    test('the purchase that grants notifies the surfaces watching', () async {
      final entitlement = BookQuotaEntitlement(StoredEntitlement());
      var notified = false;
      entitlement.addListener(() => notified = true);

      await entitlement.grant();

      expect(notified, isTrue);
      entitlement.dispose();
    });
  });

  group("komiro's format rule over CarinaEntitlement", () {
    FreeKindEntitlement gate() =>
        FreeKindEntitlement(StoredEntitlement(), {epubKind, pdfKind});

    test('EPUB is free', () {
      expect(gate().allows(subject: epubKind), isTrue);
    });

    test('PDF is free', () {
      expect(gate().allows(subject: pdfKind), isTrue);
    });

    test('CBZ is blocked for a free user', () {
      expect(gate().allows(subject: cbzKind), isFalse);
    });

    test('CBZ is allowed once paid', () async {
      final stored = StoredEntitlement();
      await stored.grant();
      final entitlement = FreeKindEntitlement(stored, {epubKind, pdfKind});

      expect(entitlement.allows(subject: cbzKind), isTrue);
    });

    test('Divina is blocked for a free user', () {
      expect(gate().allows(subject: divinaKind), isFalse);
    });

    test('Divina is allowed once paid', () async {
      final stored = StoredEntitlement();
      await stored.grant();
      final entitlement = FreeKindEntitlement(stored, {epubKind, pdfKind});

      expect(entitlement.allows(subject: divinaKind), isTrue);
    });
  });

  group('one contract, both rules', () {
    test('both are a CarinaEntitlement the facet can hold', () {
      expect(
        BookQuotaEntitlement(StoredEntitlement()),
        isA<CarinaEntitlement>(),
      );
      expect(
        FreeKindEntitlement(StoredEntitlement(), {epubKind}),
        isA<CarinaEntitlement>(),
      );
    });

    test('both persist through the same stored flag', () async {
      final stored = StoredEntitlement();
      final counted = BookQuotaEntitlement(stored, lifetimeCount: 9);
      final kinded = FreeKindEntitlement(stored, {epubKind});

      await stored.grant();

      expect(counted.allows(), isTrue);
      expect(kinded.allows(subject: cbzKind), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina_entitled'), isTrue);
    });

    test('the always-entitled case allows everything', () {
      const entitlement = UnmeteredEntitlement();

      expect(entitlement.isEntitled, isTrue);
      expect(entitlement.allows(subject: divinaKind, quantity: 999), isTrue);
    });
  });
}
