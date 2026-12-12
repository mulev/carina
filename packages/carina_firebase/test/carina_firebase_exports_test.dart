import 'package:carina/observability.dart';
import 'package:carina_firebase/carina_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether [S] is a subtype of [T], asked without building either.
///
/// Every adapter's default constructor reaches `FirebaseX.instance`, which
/// throws until `Firebase.initializeApp` has completed, so the contract
/// between the two packages is checked at the type level rather than on an
/// instance.
bool isSubtype<S, T>() => <S>[] is List<T>;

void main() {
  group('carina_firebase', () {
    test('every adapter implements the carina interface it stands in for', () {
      expect(isSubtype<FirebaseCrashReporter, CrashReporter>(), isTrue);
      expect(
        isSubtype<FirebasePerformanceMonitor, PerformanceMonitor>(),
        isTrue,
      );
      expect(isSubtype<FirebasePerformanceTrace, PerformanceTrace>(), isTrue);
      expect(isSubtype<FirebaseAnalyticsService, AnalyticsService>(), isTrue);
      expect(
        isSubtype<FirebaseRemoteConfigService, RemoteConfigService>(),
        isTrue,
      );
    });

    test('the bootstrap entrypoint is exported', () {
      expect(registerFirebaseObservability, isA<Function>());
    });
  });
}
