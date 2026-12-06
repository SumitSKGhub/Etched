import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import 'biometric_gate.dart';

/// `local_auth` implementation.
///
/// Biometrics first; the device PIN/pattern is accepted as a fallback
/// (`biometricOnly: false`) so a user without enrolled fingerprints is not
/// locked out. Fails closed: anything unexpected counts as [GateResult.denied].
class LocalAuthBiometricGate implements BiometricGate {
  LocalAuthBiometricGate({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<GateResult> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(localizedReason: reason);
      return ok ? GateResult.approved : GateResult.denied;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled =>
          // noBiometrics* with a PIN set is handled by the fallback above, so
          // reaching these means there is no lock at all.
          GateResult.unavailable,
        _ => GateResult.denied,
      };
    } on Object catch (e) {
      debugPrint('[security] biometric check failed: ${e.runtimeType}');
      return GateResult.denied;
    }
  }
}
