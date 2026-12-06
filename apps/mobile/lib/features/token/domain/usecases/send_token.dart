import '../../../../core/result/result.dart';
import '../entities/transfer_draft.dart';
import '../repositories/token_repository.dart';

/// Sends a draft the user has confirmed. Returns the transaction hash.
class SendToken {
  const SendToken(this._repository);

  final TokenRepository _repository;

  Future<Result<String>> call(TransferDraft draft) =>
      _repository.sendToken(recipient: draft.recipient, amount: draft.amount);
}
