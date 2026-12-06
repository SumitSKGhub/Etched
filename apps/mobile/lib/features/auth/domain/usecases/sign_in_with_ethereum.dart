import '../../../../core/result/result.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class SignInWithEthereum {
  const SignInWithEthereum(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call({
    required String address,
    required int chainId,
  }) => _repository.signIn(address: address, chainId: chainId);
}
