import '../../../../core/result/result.dart';
import '../entities/wallet_session.dart';

/// Contract between the wallet feature's domain and whatever provides wallets
/// (today Reown/WalletConnect). Implemented in the data layer.
abstract interface class WalletRepository {
  /// Opens the wallet picker and resolves when the user approves or gives up.
  Future<Result<WalletSession>> connect();

  /// Ends the session on both sides and clears it locally.
  Future<Result<void>> disconnect();

  /// The session saved from a previous run, or `null` if there is none.
  Future<Result<WalletSession?>> restoreSession();

  /// Emits whenever the session changes: connected, switched chain, or
  /// `null` when it ends (including from the wallet's side).
  Stream<WalletSession?> get sessionChanges;

  /// Asks the wallet to sign and send a zero-value transaction calling [to]
  /// with [data] (0x-hex call data) on Sepolia. Returns the transaction hash.
  Future<Result<String>> sendTransaction({
    required String to,
    required String data,
  });

  /// Asks the wallet to sign [message] with `personal_sign` (no gas, no
  /// transaction). Returns the 0x-hex signature.
  Future<Result<String>> signMessage(String message);
}
