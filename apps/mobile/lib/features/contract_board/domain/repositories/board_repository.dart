import '../../../../core/result/result.dart';
import '../entities/board_message.dart';
import '../../../../core/chain/transaction_status.dart';

abstract interface class BoardRepository {
  /// The newest [limit] messages, newest first. Free read, no wallet.
  Future<Result<List<BoardMessage>>> getLatestMessages({int limit = 20});

  /// Asks the connected wallet to send `postMessage(text)`. Resolves with the
  /// transaction hash once the wallet has signed and broadcast it. This is not
  /// confirmation: see [waitForConfirmation].
  Future<Result<String>> postMessage(String text);

  /// Waits until [transactionHash] is mined (or times out) and reports the
  /// final status.
  Future<Result<TransactionStatus>> waitForConfirmation(String transactionHash);
}
