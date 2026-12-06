import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../entities/eth_balance.dart';
import '../repositories/balance_repository.dart';

class GetEthBalance {
  const GetEthBalance(this._repository);

  final BalanceRepository _repository;

  static final _addressPattern = RegExp(r'^0x[0-9a-fA-F]{40}$');

  /// Rejects malformed addresses before any network call.
  Future<Result<EthBalance>> call(String address) async {
    if (!_addressPattern.hasMatch(address)) {
      return const Err(ValidationFailure('Invalid wallet address'));
    }
    return _repository.getEthBalance(address);
  }
}
