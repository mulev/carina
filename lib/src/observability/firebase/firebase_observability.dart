import 'package:firebase_core/firebase_core.dart';

import '../../utils/carina_logger.dart';
import '../observability_bootstrap.dart';

/// Brings Firebase up with the app's [options] and registers whatever
/// [buildServices] returns, carrying on without observability when the backend
/// cannot be reached.
///
/// This is the Firebase half of [bootstrapObservability], which stays
/// backend-agnostic on purpose. [options] comes from the caller because
/// `DefaultFirebaseOptions` is generated per app and cannot live in a
/// framework.
///
/// Returns whether the services went live, so the caller can act on a backend
/// that is down rather than discovering it from silent no-ops. Without
/// [onError] the failure is logged through [CarinaLogger], which by then has
/// nowhere remote to forward it either.
Future<bool> registerFirebaseObservability({
  required FirebaseOptions options,
  required ObservabilityServices Function() buildServices,
  void Function(Object error, StackTrace stack)? onError,
}) => bootstrapObservability(
  initializeBackend: () => Firebase.initializeApp(options: options),
  buildServices: buildServices,
  onError:
      onError ??
      (error, stack) => CarinaLogger.error(
        'Observability unavailable — continuing without it',
        error: error,
        stackTrace: stack,
      ),
);
