/// Remote switches. Every flag has a safe local default, so the app behaves
/// sensibly offline or when the flag service is not configured.
abstract interface class FeatureFlags {
  /// Master switch for sending tokens. Off = Send button disabled.
  bool get tokenSendEnabled;

  /// Biometric confirmation before sending. Default on.
  bool get biometricLockEnabled;

  /// Fetch fresh values. Never throws; on failure the old values stay.
  Future<void> refresh();
}

/// Local defaults only. Used without Firebase, and as the fallback values.
class DefaultFeatureFlags implements FeatureFlags {
  const DefaultFeatureFlags();

  static const defaults = <String, bool>{
    FlagKeys.tokenSendEnabled: true,
    FlagKeys.biometricLockEnabled: true,
  };

  @override
  bool get tokenSendEnabled => true;

  @override
  bool get biometricLockEnabled => true;

  @override
  Future<void> refresh() async {}
}

/// Remote Config key names (must match the Firebase console exactly).
abstract final class FlagKeys {
  static const tokenSendEnabled = 'token_send_enabled';
  static const biometricLockEnabled = 'biometric_lock_enabled';
}
