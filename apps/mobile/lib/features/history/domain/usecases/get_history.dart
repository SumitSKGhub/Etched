import '../../../../core/result/result.dart';
import '../entities/transaction_record.dart';
import '../repositories/history_repository.dart';

class GetHistory {
  const GetHistory(this._repository);

  final HistoryRepository _repository;

  Future<Result<List<TransactionRecord>>> call(String owner) =>
      _repository.list(owner);
}
