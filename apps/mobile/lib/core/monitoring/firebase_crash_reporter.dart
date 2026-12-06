import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'crash_reporter.dart';

/// Crashlytics implementation. Reports the error's *type* and stack, never
/// its message, because messages can carry request details or addresses.
class FirebaseCrashReporter implements CrashReporter {
  const FirebaseCrashReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) => FirebaseCrashlytics.instance.recordError(
    RedactedError(error.runtimeType),
    stack,
    reason: 'redacted',
    fatal: fatal,
  );

  @override
  void testCrash() => FirebaseCrashlytics.instance.crash();
}

/// Stand-in for the original error: only its type name survives.
class RedactedError implements Exception {
  const RedactedError(this.type);

  final Type type;

  @override
  String toString() => 'Error of type $type (message withheld)';
}
