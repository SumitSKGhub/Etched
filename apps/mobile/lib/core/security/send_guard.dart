import '../error/failure.dart';
import '../result/result.dart';
import 'biometric_gate.dart';

/// Runs the biometric gate before a transaction and turns its outcome into a
/// `Result`, so every sending Bloc handles it the same way.
class SendGuard {
  const SendGuard({required this._gate, required this._enabled});

  final BiometricGate _gate;

  /// Feature flag. When false the check is skipped (Remote Config, Stage 8).
  final bool _enabled;

  Future<Result<void>> confirm(String reason) async {
    if (!_enabled) return const Ok(null);
    return switch (await _gate.authenticate(reason)) {
      GateResult.approved => const Ok(null),
      GateResult.denied => const Err(
        AuthFailure('Confirmation cancelled. Nothing was sent.'),
      ),
      GateResult.unavailable => const Err(
        AuthFailure('Set a screen lock on this phone to send transactions.'),
      ),
    };
  }
}
