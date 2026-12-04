import '../../../../core/result/result.dart';
import '../entities/wallet_session.dart';
import '../repositories/wallet_repository.dart';

class RestoreWalletSession {
  const RestoreWalletSession(this._repository);

  final WalletRepository _repository;

  Future<Result<WalletSession?>> call() => _repository.restoreSession();
}
