import 'package:etched/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all flavors target Sepolia', () {
    expect(AppConfig.dev().chainId, 11155111);
    expect(AppConfig.staging().chainId, 11155111);
    expect(AppConfig.prod().chainId, 11155111);
  });

  test('pinning is off in dev, on in staging and prod', () {
    expect(AppConfig.dev().certificatePinningEnabled, isFalse);
    expect(AppConfig.staging().certificatePinningEnabled, isTrue);
    expect(AppConfig.prod().certificatePinningEnabled, isTrue);
  });

  test('dev API defaults to the Android emulator host address', () {
    expect(AppConfig.dev().apiBaseUrl, 'http://10.0.2.2:3000');
  });

  test('missingSecrets lists every empty required define', () {
    // Tests run without --dart-define, so both secrets are empty.
    expect(AppConfig.dev().missingSecrets, ['RPC_URL', 'REOWN_PROJECT_ID']);
  });

  test('pinned flavors also require the certificate fingerprint', () {
    expect(AppConfig.staging().missingSecrets, contains('API_CERT_SHA256'));
    expect(AppConfig.prod().missingSecrets, contains('API_CERT_SHA256'));
    expect(AppConfig.dev().missingSecrets, isNot(contains('API_CERT_SHA256')));
  });
}
