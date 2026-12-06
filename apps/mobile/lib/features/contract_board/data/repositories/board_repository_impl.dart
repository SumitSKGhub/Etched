import 'package:dio/dio.dart';
import 'package:web3dart/json_rpc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../domain/entities/board_message.dart';
import '../../domain/entities/transaction_status.dart';
import '../../domain/repositories/board_repository.dart';
import '../datasources/board_data_source.dart';

class BoardRepositoryImpl implements BoardRepository {
  const BoardRepositoryImpl({
    required this._dataSource,
    required this._wallet,
    this.pollInterval = const Duration(seconds: 3),
    this.confirmationTimeout = const Duration(minutes: 2),
  });

  final BoardDataSource _dataSource;
  final WalletRepository _wallet;
  final Duration pollInterval;
  final Duration confirmationTimeout;

  @override
  Future<Result<List<BoardMessage>>> getLatestMessages({int limit = 20}) async {
    try {
      final count = await _dataSource.getMessageCount();
      if (count == 0) return const Ok([]);
      final take = limit < count ? limit : count;
      final page = await _dataSource.getMessages(
        offset: count - take,
        limit: take,
      );
      // Contract returns oldest first; the UI wants newest first.
      return Ok(page.reversed.toList());
    } on Object catch (e) {
      return Err(_mapRead(e));
    }
  }

  @override
  Future<Result<String>> postMessage(String text) {
    final data = _dataSource.encodePostMessage(text);
    return _wallet.sendTransaction(to: _dataSource.contractAddress, data: data);
  }

  @override
  Future<Result<TransactionStatus>> waitForConfirmation(
    String transactionHash,
  ) async {
    final deadline = DateTime.now().add(confirmationTimeout);
    while (true) {
      try {
        final status = await _dataSource.getTransactionStatus(transactionHash);
        if (status != null) return Ok(status);
      } on Object catch (e) {
        // A single failed poll is not fatal; keep trying until the deadline.
        if (!DateTime.now().isBefore(deadline)) return Err(_mapRead(e));
      }
      if (!DateTime.now().isBefore(deadline)) {
        return const Err(NetworkFailure('Confirmation timed out'));
      }
      await Future<void>.delayed(pollInterval);
    }
  }

  Failure _mapRead(Object e) => switch (e) {
    DioException() => const NetworkFailure('Could not reach the network'),
    RPCError(:final message) => ChainFailure(message),
    _ => const UnknownFailure('Could not load messages'),
  };
}
