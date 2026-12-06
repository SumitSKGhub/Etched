import 'package:dio/dio.dart';

import '../../../../core/chain/transaction_status.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/transaction_record.dart';
import '../../domain/repositories/history_repository.dart';
import '../datasources/history_local_data_source.dart';
import '../datasources/receipt_data_source.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  const HistoryRepositoryImpl({required this._local, required this._receipts});

  final HistoryLocalDataSource _local;
  final ReceiptDataSource _receipts;

  @override
  Future<Result<void>> add(TransactionRecord record) =>
      _storage(() => _local.put(record));

  @override
  Future<Result<void>> updateStatus(String hash, TransactionStatus status) =>
      _storage(() => _local.updateStatus(hash, status));

  @override
  Future<Result<List<TransactionRecord>>> list(String owner) async {
    try {
      final records = await _local.recordsOf(owner);
      records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Ok(records);
    } on Object {
      return const Err(StorageFailure('Could not read saved history'));
    }
  }

  @override
  Future<Result<void>> refreshPending(String owner) async {
    final List<TransactionRecord> records;
    try {
      records = await _local.recordsOf(owner);
    } on Object {
      return const Err(StorageFailure('Could not read saved history'));
    }

    Failure? firstFailure;
    for (final record in records.where((r) => r.isPending)) {
      try {
        final status = await _receipts.getStatus(record.hash);
        // null = still not mined: leave it pending.
        if (status != null) await _local.updateStatus(record.hash, status);
      } on DioException {
        firstFailure ??= const NetworkFailure('Could not reach the network');
      } on Object {
        firstFailure ??= const UnknownFailure('Could not check transactions');
      }
    }
    return firstFailure == null ? const Ok(null) : Err(firstFailure);
  }

  @override
  Future<Result<void>> clear(String owner) =>
      _storage(() => _local.deleteAllOf(owner));

  Future<Result<void>> _storage(Future<void> Function() action) async {
    try {
      await action();
      return const Ok(null);
    } on Object {
      return const Err(StorageFailure('Could not save history'));
    }
  }
}
