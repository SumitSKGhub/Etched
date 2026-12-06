import '../error/failure.dart';
import '../result/result.dart';
import 'biometric_gate.dart';

/// Runs the biometric gate before a transaction and turns its outcome into a
/// `Result`, so every sending Bloc handles it the same way.
class SendGuard {
  const SendGuard({required this._gate, required this._isEnabled});

  final BiometricGate _gate;

  /// Feature flag (Remote Config `biometric_lock_enabled`). When it returns
  /// false the check is skipped.
  final bool Function() _isEnabled;

  Future<Result<void>> confirm(String reason) async {
    if (!_isEnabled()) return const Ok(null);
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
