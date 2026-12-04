import '../../../../core/result/result.dart';
import '../repositories/wallet_repository.dart';

class DisconnectWallet {
  const DisconnectWallet(this._repository);

  final WalletRepository _repository;

  Future<Result<void>> call() => _repository.disconnect();
}
