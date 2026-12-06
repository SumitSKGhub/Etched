import '../../../../core/result/result.dart';
import '../repositories/history_repository.dart';

class ClearHistory {
  const ClearHistory(this._repository);

  final HistoryRepository _repository;

  Future<Result<void>> call(String owner) => _repository.clear(owner);
}
