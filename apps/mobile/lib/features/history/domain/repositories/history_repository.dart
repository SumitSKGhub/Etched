import '../../../../core/chain/transaction_status.dart';
import '../../../../core/result/result.dart';
import '../entities/transaction_record.dart';

abstract interface class HistoryRepository {
  /// Saves a new record (replaces one with the same hash).
  Future<Result<void>> add(TransactionRecord record);

  Future<Result<void>> updateStatus(String hash, TransactionStatus status);

  /// Records of [owner], newest first. Works offline.
  Future<Result<List<TransactionRecord>>> list(String owner);

  /// Asks the chain about every pending record of [owner] and saves the new
  /// status of those that were mined. Needs the network; records stay
  /// untouched if it is unreachable.
  Future<Result<void>> refreshPending(String owner);

  /// Deletes all records of [owner].
  Future<Result<void>> clear(String owner);
}
