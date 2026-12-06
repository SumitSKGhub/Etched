import '../../../../core/result/result.dart';
import '../entities/eth_balance.dart';

abstract interface class BalanceRepository {
  /// Native ETH balance of [address] on the configured network.
  Future<Result<EthBalance>> getEthBalance(String address);
}
