import 'package:carina/carina.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what it was asked to do into [log], so a test reads one ordered
/// list instead of four booleans.
CarinaRegistration _recording(
  String id,
  List<String> log, {
  Object? failWith,
  Object? rollbackFailsWith,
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

    test('an empty list returns null and touches nothing', () async {
      expect(await CarinaRegistry.register([]), isNull);
    });

    test(
      'rolls the applied ones back in reverse and names the failure',
      () async {
        final log = <String>[];

        final failed = await CarinaRegistry.register([
          _recording('a', log),
          _recording('b', log),
          _recording('c', log, failWith: StateError('boom')),
          _recording('d', log),
        ]);

        expect(failed, 'c');
        expect(log, [
          'apply:a',
          'apply:b',
          'apply:c',
          'rollback:b',
          'rollback:a',
        ]);
      },
    );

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

      expect(failed, 'b');
      expect(reported, ['b']);
      expect(seenStack, isNotNull);
      expect(log, ['apply:a', 'apply:b', 'rollback:a']);
    });

    test(
      'a failure with no onError is still rolled back and reported',
      () async {
        final log = <String>[];

        final failed = await CarinaRegistry.register([
          _recording('a', log),
          _recording('b', log, failWith: StateError('boom')),
        ]);

        expect(failed, 'b');
        expect(log, ['apply:a', 'apply:b', 'rollback:a']);
      },
    );

    test('a throwing rollback does not strand the ones behind it', () async {
      final log = <String>[];

      final failed = await CarinaRegistry.register([
        _recording('a', log),
        _recording('b', log, rollbackFailsWith: StateError('rollback boom')),
        _recording('c', log, failWith: StateError('boom')),
      ]);

      expect(failed, 'c');
      expect(log, [
        'apply:a',
        'apply:b',
        'apply:c',
        'rollback:b',
        'rollback:a',
      ]);
    });

    test(
      'one with no rollback registers, and the undo pass skips it',
      () async {
        final log = <String>[];

        final failed = await CarinaRegistry.register([
          CarinaRegistration(
            id: 'no_teardown',
            apply: () async => log.add('apply:no_teardown'),
          ),
          _recording('b', log),
          _recording('c', log, failWith: StateError('boom')),
        ]);

        expect(failed, 'c');
        expect(log, ['apply:no_teardown', 'apply:b', 'apply:c', 'rollback:b']);
      },
    );
  });
}
