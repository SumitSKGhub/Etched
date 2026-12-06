import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import 'feature_flags.dart';

/// Remote Config implementation. Starts from local defaults; a failed fetch
/// (offline, throttled) leaves the last known values in place.
class FirebaseFeatureFlags implements FeatureFlags {
  FirebaseFeatureFlags._(this._config);

  final FirebaseRemoteConfig _config;

  static Future<FirebaseFeatureFlags> create() async {
    final config = FirebaseRemoteConfig.instance;
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        // Debug builds fetch every time so changes show up while testing.
        minimumFetchInterval: kDebugMode
            ? Duration.zero
            : const Duration(hours: 1),
      ),
    );
    await config.setDefaults(DefaultFeatureFlags.defaults);
    return FirebaseFeatureFlags._(config);
  }

  @override
  bool get tokenSendEnabled => _config.getBool(FlagKeys.tokenSendEnabled);

  @override
  bool get biometricLockEnabled =>
      _config.getBool(FlagKeys.biometricLockEnabled);

  @override
  Future<void> refresh() async {
    try {
      await _config.fetchAndActivate();
    } on Object catch (e) {
      debugPrint('[flags] refresh failed: ${e.runtimeType}');
    }
  }
}
