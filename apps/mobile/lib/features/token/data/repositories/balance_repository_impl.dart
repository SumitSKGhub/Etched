import 'package:dio/dio.dart';
import 'package:web3dart/json_rpc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/eth_balance.dart';
import '../../domain/repositories/balance_repository.dart';
import '../datasources/balance_data_source.dart';

class BalanceRepositoryImpl implements BalanceRepository {
  const BalanceRepositoryImpl(this._dataSource);

  final BalanceDataSource _dataSource;

  @override
  Future<Result<EthBalance>> getEthBalance(String address) async {
    try {
      final wei = await _dataSource.getBalanceWei(address);
      return Ok(EthBalance(wei));
    } on DioException {
      return const Err(NetworkFailure('Could not reach the network'));
    } on RPCError catch (e) {
      return Err(ChainFailure(e.message));
    } on Object {
      return const Err(UnknownFailure('Could not load balance'));
    }
  }
}
