/// Outcome of asking the user to prove they are present.
enum GateResult {
  /// Fingerprint, face or device PIN accepted.
  approved,

  /// Cancelled, failed or timed out. Treat as "no".
  denied,

  /// The phone has no screen lock at all, so there is nothing to ask.
  unavailable,
}

/// Asks the operating system to confirm the person holding the phone is its
/// owner. Kept as an interface so Blocs can be tested with a fake and the
/// `local_auth` package stays a detail.
abstract interface class BiometricGate {
  Future<GateResult> authenticate(String reason);
}
