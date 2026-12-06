import '../../../../core/chain/transaction_status.dart';
import '../../domain/entities/token_info.dart';

/// Reads the token contract. May throw network/RPC exceptions; the repository
/// maps them to Failures.
abstract interface class TokenDataSource {
  /// Address of the token contract (0x-hex, EIP-55).
  String get contractAddress;

  Future<TokenInfo> getInfo();

  /// Balance of [owner] in the token's smallest unit.
  Future<BigInt> balanceOf(String owner);

  /// ABI-encoded call data (0x-hex) for `transfer(to, amount)`.
  String encodeTransfer({required String to, required BigInt amount});

  /// Estimated network fee in wei for that transfer: gas estimate times the
  /// current gas price.
  Future<BigInt> estimateTransferFeeWei({
    required String from,
    required String to,
    required BigInt amount,
  });

  /// Receipt outcome, or `null` while the transaction is not mined yet.
  Future<TransactionStatus?> getTransactionStatus(String transactionHash);
}
