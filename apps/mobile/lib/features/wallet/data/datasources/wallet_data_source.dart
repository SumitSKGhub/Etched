import '../../domain/entities/wallet_session.dart';

/// Thrown when the user closes the wallet picker without connecting.
class WalletConnectionCancelledException implements Exception {
  const WalletConnectionCancelledException();
}

/// Thrown when the chosen wallet app is not installed.
class WalletNotInstalledException implements Exception {
  const WalletNotInstalledException();
}

/// Anything that goes wrong inside the wallet SDK.
class WalletSdkException implements Exception {
  const WalletSdkException(this.message);

  final String message;

  @override
  String toString() => 'WalletSdkException: $message';
}

/// The only seam to the wallet SDK. Implementations may throw the exceptions
/// above; the repository turns them into `Failure`s.
abstract interface class WalletDataSource {
  Future<WalletSession> connect();

  Future<void> disconnect();

  Future<WalletSession?> restoreSession();

  Stream<WalletSession?> get sessionChanges;
}
