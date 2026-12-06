import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'analytics_service.dart';
import 'crash_reporter.dart';
import 'feature_flags.dart';
import 'firebase_analytics_service.dart';
import 'firebase_crash_reporter.dart';
import 'firebase_feature_flags.dart';

/// The three monitoring services, created together at startup.
class Monitoring {
  const Monitoring({
    required this.crashReporter,
    required this.analytics,
    required this.flags,
  });

  /// No-op everywhere: tests, CI, or Firebase not configured.
  const Monitoring.disabled()
    : crashReporter = const NoopCrashReporter(),
      analytics = const NoopAnalyticsService(),
      flags = const DefaultFeatureFlags();

  final CrashReporter crashReporter;
  final AnalyticsService analytics;
  final FeatureFlags flags;

  /// Starts Firebase. If it is not configured (no `google-services.json`) or
  /// fails, returns [Monitoring.disabled] so the app still runs.
  static Future<Monitoring> initialize() async {
    try {
      await Firebase.initializeApp();
      final flags = await FirebaseFeatureFlags.create();
      return Monitoring(
        crashReporter: const FirebaseCrashReporter(),
        analytics: const FirebaseAnalyticsService(),
        flags: flags,
      );
    } on Object catch (e) {
      debugPrint(
        '[monitoring] Firebase unavailable (${e.runtimeType}); '
        'crash reports, analytics and remote flags are off.',
      );
      return const Monitoring.disabled();
    }
  }
}
