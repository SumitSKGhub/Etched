import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../entities/token_balance.dart';
import '../repositories/token_repository.dart';

class GetTokenBalance {
  const GetTokenBalance(this._repository);

  final TokenRepository _repository;

  static final _address = RegExp(r'^0x[0-9a-fA-F]{40}$');

  Future<Result<TokenBalance>> call(String owner) async {
    if (!_address.hasMatch(owner)) {
      return const Err(ValidationFailure('Invalid wallet address'));
    }
    return _repository.getBalance(owner);
  }
}
