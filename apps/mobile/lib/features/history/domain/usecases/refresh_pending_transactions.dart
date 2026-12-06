import '../../../../core/result/result.dart';
import '../repositories/history_repository.dart';

class RefreshPendingTransactions {
  const RefreshPendingTransactions(this._repository);

  final HistoryRepository _repository;

  Future<Result<void>> call(String owner) => _repository.refreshPending(owner);
}
