import '../../../../core/result/result.dart';
import '../entities/transaction_record.dart';
import '../repositories/history_repository.dart';

class RecordTransaction {
  const RecordTransaction(this._repository);

  final HistoryRepository _repository;

  Future<Result<void>> call(TransactionRecord record) =>
      _repository.add(record);
}
