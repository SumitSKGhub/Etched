import '../../../../core/chain/transaction_status.dart';
import '../../../../core/result/result.dart';
import '../repositories/history_repository.dart';

class UpdateTransactionStatus {
  const UpdateTransactionStatus(this._repository);

  final HistoryRepository _repository;

  Future<Result<void>> call(String hash, TransactionStatus status) =>
      _repository.updateStatus(hash, status);
}
