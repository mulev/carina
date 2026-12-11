// Ported from fablum's `unlock_service_test.dart`: the 13 flag, persistence,
// first-run and listener cases. The 12 book-count cases stay in fablum — they
// test the count rule, which is the thing this facet refuses to own. The
// donor's `hasExistingBooks` database probe becomes the injected
// `grantOnFirstRun`, so the `SELECT COUNT(*) FROM books` stays in the app too.
import 'package:carina/monetization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StoredEntitlement', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    tearDown(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    });

    test('is not entitled before anything is granted', () {
      expect(StoredEntitlement().isEntitled, isFalse);
    });

    test('grant persists the flag', () async {
      final entitlement = StoredEntitlement();

      await entitlement.grant();

      expect(entitlement.isEntitled, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina_entitled'), isTrue);
    });

    test('revoke clears the flag and persists it', () async {
      final entitlement = StoredEntitlement();
      await entitlement.grant();

      await entitlement.revoke();

      expect(entitlement.isEntitled, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina_entitled'), isFalse);
    });

    test('load reads the persisted flag', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('carina_entitled', true);
      final entitlement = StoredEntitlement();

      await entitlement.load();

      expect(entitlement.isEntitled, isTrue);
    });

    test('load grants on a first run the app vouches for', () async {
      final entitlement = StoredEntitlement(grantOnFirstRun: () async => true);

      await entitlement.load();

      expect(entitlement.isEntitled, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina_entitled'), isTrue);
    });

    test('load writes false when the first run is not vouched for', () async {
      final entitlement = StoredEntitlement(grantOnFirstRun: () async => false);

      await entitlement.load();

      expect(entitlement.isEntitled, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina_entitled'), isFalse);
    });

    test('load does not grant once the key exists', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('carina_entitled', false);
      final entitlement = StoredEntitlement(grantOnFirstRun: () async => true);

      await entitlement.load();

      expect(entitlement.isEntitled, isFalse);
    });

    test('a later launch never grandfathers a free user', () async {
      // First launch: the app vouches for nothing, so the key is written.
      await StoredEntitlement(grantOnFirstRun: () async => false).load();

      // Second launch, same preferences: the app would vouch now, too late.
      final second = StoredEntitlement(grantOnFirstRun: () async => true);
      await second.load();

      expect(second.isEntitled, isFalse);
    });

    test('load without a first-run probe leaves the user free', () async {
      final entitlement = StoredEntitlement();

      await entitlement.load();

      expect(entitlement.isEntitled, isFalse);
    });

    test('grant notifies listeners', () async {
      final entitlement = StoredEntitlement();
      var notified = false;
      entitlement.addListener(() => notified = true);

      await entitlement.grant();

      expect(notified, isTrue);
      entitlement.dispose();
    });

    test('revoke notifies listeners', () async {
      final entitlement = StoredEntitlement();
      await entitlement.grant();
      var notified = false;
      entitlement.addListener(() => notified = true);

      await entitlement.revoke();

      expect(notified, isTrue);
      entitlement.dispose();
    });

    test('allows mirrors isEntitled when no rule was supplied', () async {
      final entitlement = StoredEntitlement();

      expect(entitlement.allows(), isFalse);
      await entitlement.grant();
      expect(entitlement.allows(), isTrue);
    });

    test('allows asks the rule the app supplied', () async {
      final entitlement = StoredEntitlement(
        rule: (entitlement, subject, quantity) =>
            entitlement.isEntitled || quantity <= 2,
      );

      expect(entitlement.allows(quantity: 2), isTrue);
      expect(entitlement.allows(quantity: 3), isFalse);
      await entitlement.grant();
      expect(entitlement.allows(quantity: 3), isTrue);
    });

    test('the rule sees the subject untouched', () {
      Object? seen;
      StoredEntitlement(
        rule: (_, subject, _) {
          seen = subject;
          return true;
        },
      ).allows(subject: 'anything at all');

      expect(seen, 'anything at all');
    });

    // The adoption case, measured on fablum: paying users already carry the
    // app's own unlock flag, written by releases that shipped before carina
    // existed. Reading `carina_entitled` instead takes their purchase away.
    group('a key the app already ships', () {
      test('a flag written before adoption reads back as entitled', () async {
        SharedPreferences.setMockInitialValues({'premium_unlocked': true});
        var asked = false;
        final entitlement = StoredEntitlement(
          key: 'premium_unlocked',
          grantOnFirstRun: () async {
            asked = true;
            return false;
          },
        );

        await entitlement.load();

        expect(entitlement.isEntitled, isTrue);
        expect(
          asked,
          isFalse,
          reason: 'a user who already paid is not a first run',
        );
      });

      test('keeps writing the key the app already reads', () async {
        final entitlement = StoredEntitlement(key: 'premium_unlocked');

        await entitlement.grant();

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('premium_unlocked'), isTrue);
        expect(prefs.getBool('carina_entitled'), isNull);
      });
    });
  });
}
