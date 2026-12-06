import '../entities/wallet_session.dart';
import '../repositories/wallet_repository.dart';

class WatchWalletSession {
  const WatchWalletSession(this._repository);

  final WalletRepository _repository;

  Stream<WalletSession?> call() => _repository.sessionChanges;
}
