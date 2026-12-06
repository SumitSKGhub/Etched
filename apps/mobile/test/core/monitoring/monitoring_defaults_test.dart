import 'package:etched/core/monitoring/analytics_service.dart';
import 'package:etched/core/monitoring/crash_reporter.dart';
import 'package:etched/core/monitoring/feature_flags.dart';
import 'package:etched/core/monitoring/firebase_crash_reporter.dart';
import 'package:etched/core/monitoring/monitoring.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('disabled monitoring never throws and flags default to on', () async {
    const monitoring = Monitoring.disabled();

    await monitoring.crashReporter.recordError(StateError('x'), null);
    await monitoring.analytics.log('anything');
    await monitoring.flags.refresh();

    expect(monitoring.crashReporter, isA<NoopCrashReporter>());
    expect(monitoring.analytics, isA<NoopAnalyticsService>());
    expect(monitoring.flags.tokenSendEnabled, isTrue);
    expect(monitoring.flags.biometricLockEnabled, isTrue);
  });

  test('local defaults match the Remote Config key names', () {
    expect(DefaultFeatureFlags.defaults.keys, [
      'token_send_enabled',
      'biometric_lock_enabled',
    ]);
    expect(DefaultFeatureFlags.defaults.values, everyElement(isTrue));
  });

  test('analytics event names match the PRD', () {
    expect(
      [
        AnalyticsEvents.walletConnectStarted,
        AnalyticsEvents.walletConnectSucceeded,
        AnalyticsEvents.walletConnectFailed,
        AnalyticsEvents.siweLoginSucceeded,
        AnalyticsEvents.messagePosted,
        AnalyticsEvents.txSent,
        AnalyticsEvents.txConfirmed,
        AnalyticsEvents.txFailed,
      ],
      [
        'wallet_connect_started',
        'wallet_connect_succeeded',
        'wallet_connect_failed',
        'siwe_login_succeeded',
        'message_posted',
        'tx_sent',
        'tx_confirmed',
        'tx_failed',
      ],
    );
  });

  test('crash reports carry the error type, never its message', () {
    final redacted = RedactedError(
      const FormatException('0xSECRET').runtimeType,
    );

    expect(redacted.toString(), contains('FormatException'));
    expect(redacted.toString(), isNot(contains('SECRET')));
  });
}
