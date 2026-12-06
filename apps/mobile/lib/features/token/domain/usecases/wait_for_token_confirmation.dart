import '../../../../core/chain/transaction_status.dart';
import '../../../../core/result/result.dart';
import '../repositories/token_repository.dart';

class WaitForTokenConfirmation {
  const WaitForTokenConfirmation(this._repository);

  final TokenRepository _repository;

  Future<Result<TransactionStatus>> call(String transactionHash) =>
      _repository.waitForConfirmation(transactionHash);
}
