import '../../domain/entities/board_message.dart';
import '../../../../core/chain/transaction_status.dart';

/// Talks to the MessageBoard contract. May throw network/RPC exceptions;
/// the repository maps them to Failures.
abstract interface class BoardDataSource {
  /// Address of the deployed contract (0x-hex, EIP-55).
  String get contractAddress;

  Future<int> getMessageCount();

  /// Messages [offset, offset + limit) in contract order (oldest first).
  Future<List<BoardMessage>> getMessages({
    required int offset,
    required int limit,
  });

  /// ABI-encoded call data (0x-hex) for `postMessage(text)`.
  String encodePostMessage(String text);

  /// Receipt outcome, or `null` while the transaction is not mined yet.
  Future<TransactionStatus?> getTransactionStatus(String transactionHash);
}
