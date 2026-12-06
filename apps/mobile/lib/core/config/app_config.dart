/// Which build variant is running.
enum Flavor { dev, staging, prod }

/// Per-flavor settings. Created once in each `main_*.dart` and passed to
/// `bootstrap`. Immutable.
///
/// Secrets and URLs come from `--dart-define` at build time, never from
/// committed code. Example:
///   flutter run --flavor dev -t lib/main_dev.dart \
///     --dart-define=RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY \
///     --dart-define=REOWN_PROJECT_ID=YOUR_ID
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.appName,
    required this.rpcUrl,
    required this.apiBaseUrl,
    required this.siweDomain,
    required this.reownProjectId,
    required this.certificatePinningEnabled,
    this.apiCertSha256 = '',
    this.chainId = sepoliaChainId,
  });

  /// Sepolia testnet. "prod" still points here: testnet only, never mainnet.
  static const int sepoliaChainId = 11155111;

  /// MessageBoard contract deployed on Sepolia (public, not a secret).
  static const String messageBoardAddress =
      '0xbe67Ff625Fe6319d17ed12D6Dc39eE3b7aB7D7a5';

  /// EtchedToken (ETCH) on Sepolia. Public, not a secret.
  static const String tokenAddress =
      '0xAc0908eb4370bb822b0C4C379FB357B5AA182b5E';

  static const String _zero = '0x0000000000000000000000000000000000000000';

  /// False until the token contract address is filled in above.
  static bool get isTokenConfigured => tokenAddress != _zero;

  final Flavor flavor;
  final String appName;
  final String rpcUrl;
  final String apiBaseUrl;

  /// Domain written into the SIWE message. Must equal the API's SIWE_DOMAIN,
  /// otherwise the server rejects the login.
  final String siweDomain;
  final String reownProjectId;
  final bool certificatePinningEnabled;

  /// SHA-256 fingerprint(s) of the API's TLS certificate, comma separated
  /// (`--dart-define=API_CERT_SHA256=...`). Used only when pinning is on.
  final String apiCertSha256;
  final int chainId;

  bool get isDev => flavor == Flavor.dev;

  /// Names of required `--dart-define` values that are empty. A missing value
  /// otherwise fails silently (`String.fromEnvironment` returns '').
  List<String> get missingSecrets => [
    if (rpcUrl.isEmpty) 'RPC_URL',
    if (reownProjectId.isEmpty) 'REOWN_PROJECT_ID',
    if (certificatePinningEnabled && apiCertSha256.isEmpty) 'API_CERT_SHA256',
  ];

  /// Dev: Android emulator reaches the host machine at 10.0.2.2.
  factory AppConfig.dev() => const AppConfig(
    flavor: Flavor.dev,
    appName: 'Etched Dev',
    rpcUrl: String.fromEnvironment('RPC_URL'),
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:3000',
    ),
    siweDomain: String.fromEnvironment(
      'SIWE_DOMAIN',
      defaultValue: 'localhost',
    ),
    reownProjectId: String.fromEnvironment('REOWN_PROJECT_ID'),
    certificatePinningEnabled: false,
  );

  factory AppConfig.staging() => const AppConfig(
    flavor: Flavor.staging,
    appName: 'Etched Staging',
    rpcUrl: String.fromEnvironment('RPC_URL'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    siweDomain: String.fromEnvironment('SIWE_DOMAIN'),
    reownProjectId: String.fromEnvironment('REOWN_PROJECT_ID'),
    certificatePinningEnabled: true,
    apiCertSha256: String.fromEnvironment('API_CERT_SHA256'),
  );

  factory AppConfig.prod() => const AppConfig(
    flavor: Flavor.prod,
    appName: 'Etched',
    rpcUrl: String.fromEnvironment('RPC_URL'),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
    siweDomain: String.fromEnvironment('SIWE_DOMAIN'),
    reownProjectId: String.fromEnvironment('REOWN_PROJECT_ID'),
    certificatePinningEnabled: true,
    apiCertSha256: String.fromEnvironment('API_CERT_SHA256'),
  );
}
