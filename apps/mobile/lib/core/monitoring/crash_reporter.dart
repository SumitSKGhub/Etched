/// Sends crashes and unexpected errors to a crash service.
///
/// Privacy rule: implementations must not send error *messages* or any user
/// data (addresses, tokens, amounts). Error type and stack trace only.
abstract interface class CrashReporter {
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  });

  /// Deliberate crash to prove reporting works end to end (dev builds only).
  void testCrash();
}

/// Used when Firebase is not configured (tests, CI, a fresh checkout).
class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {}

  @override
  void testCrash() {}
}
