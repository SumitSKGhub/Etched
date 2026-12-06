import '../../domain/entities/wallet_session.dart';

/// Thrown when the user closes the wallet picker without connecting.
class WalletConnectionCancelledException implements Exception {
  const WalletConnectionCancelledException();
}

/// Thrown when the chosen wallet app is not installed.
class WalletNotInstalledException implements Exception {
  const WalletNotInstalledException();
}

/// Thrown when the user rejects a request in their wallet.
class WalletRequestRejectedException implements Exception {
  const WalletRequestRejectedException();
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

  /// Asks the connected wallet to sign and send a transaction with no ETH
  /// value to [to] with call data [data] (0x-hex). Returns the tx hash.
  Future<String> sendTransaction({required String to, required String data});

  /// Asks the connected wallet to sign [message] (EIP-191 `personal_sign`).
  /// Costs no gas and sends nothing on-chain. Returns the 0x-hex signature.
  Future<String> signMessage(String message);
}
