/// Names of the analytics events we send. One place, so a typo cannot create
/// a second, silently different event.
abstract final class AnalyticsEvents {
  static const walletConnectStarted = 'wallet_connect_started';
  static const walletConnectSucceeded = 'wallet_connect_succeeded';
  static const walletConnectFailed = 'wallet_connect_failed';
  static const siweLoginSucceeded = 'siwe_login_succeeded';
  static const messagePosted = 'message_posted';
  static const txSent = 'tx_sent';
  static const txConfirmed = 'tx_confirmed';
  static const txFailed = 'tx_failed';
}

/// Records named usage events.
///
/// Privacy rule: no addresses, hashes, amounts, tokens or message text in
/// events or parameters. Only coarse labels such as `kind: token`.
abstract interface class AnalyticsService {
  Future<void> log(String event, {Map<String, Object>? parameters});
}

class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> log(String event, {Map<String, Object>? parameters}) async {}
}
