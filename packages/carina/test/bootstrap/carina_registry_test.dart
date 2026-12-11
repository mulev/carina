import 'package:carina/carina.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what it was asked to do into [log], so a test reads one ordered
/// list instead of four booleans.
CarinaRegistration _recording(
  String id,
  List<String> log, {
  Object? failWith,
  Object? rollbackFailsWith,
  bool isRequired = false,
}) => CarinaRegistration(
  id: id,
  apply: () async {
    log.add('apply:$id');
    if (failWith != null) throw failWith;
  },
  rollback: () {
    log.add('rollback:$id');
    if (rollbackFailsWith != null) throw rollbackFailsWith;
  },
  isRequired: isRequired,
);

void main() {
  group('CarinaRegistry.register', () {
    test('applies in declaration order and returns null', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log),
        _recording('c', log),
      ]);

      expect(failed, isNull);
      expect(log, ['apply:a', 'apply:b', 'apply:c']);
    });

    test('reports each registration as it goes live, in order', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log),
      ], onApplied: (id) => log.add('applied:$id'));

      expect(failed, isNull);
      expect(log, ['apply:a', 'applied:a', 'apply:b', 'applied:b']);
    });

    test('the one that threw is never reported as applied', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log),
        _recording('c', log, failWith: StateError('boom')),
      ], onApplied: (id) => log.add('applied:$id'));

      expect(failed, isNull);
      expect(log, [
        'apply:a',
        'applied:a',
        'apply:b',
        'applied:b',
        'apply:c',
        'rollback:c',
      ]);
    });

    test('an empty list returns null and touches nothing', () async {
      expect(await CarinaRegistry.register([]), isNull);
    });

    test('a required failure stops the run and names itself', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log, failWith: StateError('boom'), isRequired: true),
        _recording('c', log),
      ]);

      expect(failed, 'b');
      expect(log, [
        'apply:a',
        'apply:b',
        'rollback:b',
      ], reason: 'a is left up, c is never reached');
    });

    test('an optional failure leaves the ones before it installed', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log, failWith: StateError('boom')),
        _recording('c', log),
      ]);

      expect(failed, isNull);
      expect(log, ['apply:a', 'apply:b', 'rollback:b', 'apply:c']);
    });

    test('reports the failing id, its error and its stack', () async {
      final log = <String>[];
      final reported = <String>[];
      final error = StateError('boom');
      StackTrace? seenStack;

      final failed = await CarinaRegistry.register(
        [_recording('a', log), _recording('b', log, failWith: error)],
        onError: (id, thrown, stack) {
          reported.add(id);
          expect(thrown, same(error));
          seenStack = stack;
        },
      );

      expect(failed, isNull, reason: 'b is optional');
      expect(reported, ['b']);
      expect(seenStack, isNotNull);
      expect(log, ['apply:a', 'apply:b', 'rollback:b']);
    });

    test('a throwing rollback does not strand the ones behind it', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording(
          'b',
          log,
          failWith: StateError('boom'),
          rollbackFailsWith: StateError('rollback boom'),
        ),
        _recording('c', log),
      ]);

      expect(failed, isNull);
      expect(log, ['apply:a', 'apply:b', 'rollback:b', 'apply:c']);
    });

    test('one with no rollback fails without one being called', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        CarinaRegistration(
          id: 'no_teardown',
          apply: () async {
            log.add('apply:no_teardown');
            throw StateError('boom');
          },
        ),
        _recording('b', log),
      ]);

      expect(failed, isNull);
      expect(log, ['apply:no_teardown', 'apply:b']);
    });
  });
}
