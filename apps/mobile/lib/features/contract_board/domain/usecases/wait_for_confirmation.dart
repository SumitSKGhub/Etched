import '../../../../core/result/result.dart';
import '../../../../core/chain/transaction_status.dart';
import '../repositories/board_repository.dart';

/// Resolves when the transaction is mined (confirmed or reverted) or when
/// waiting gives up.
class WaitForConfirmation {
  const WaitForConfirmation(this._repository);

  final BoardRepository _repository;

  Future<Result<TransactionStatus>> call(String transactionHash) =>
      _repository.waitForConfirmation(transactionHash);
}
