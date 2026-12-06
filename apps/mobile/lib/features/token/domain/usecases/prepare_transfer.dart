import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../entities/token_amount.dart';
import '../entities/token_balance.dart';
import '../entities/transfer_draft.dart';
import '../repositories/token_repository.dart';

/// Checks what the user typed and, if it is sendable, estimates the fee so the
/// confirm screen can show recipient, amount and fee. Sends nothing.
class PrepareTransfer {
  const PrepareTransfer(this._repository);

  final TokenRepository _repository;

  static final _address = RegExp(r'^0x[0-9a-fA-F]{40}$');
  static const _zeroAddress = '0x0000000000000000000000000000000000000000';

  Future<Result<TransferDraft>> call({
    required String from,
    required String recipient,
    required String amountText,
    required TokenBalance balance,
  }) async {
    final to = recipient.trim();
    if (!_address.hasMatch(to)) {
      return const Err(ValidationFailure('Enter a valid 0x address'));
    }
    if (to.toLowerCase() == _zeroAddress) {
      return const Err(ValidationFailure('Cannot send to the zero address'));
    }
    if (to.toLowerCase() == from.toLowerCase()) {
      return const Err(ValidationFailure('Cannot send to yourself'));
    }

    final amount = TokenAmount.parse(amountText, balance.info.decimals);
    if (amount == null) {
      return Err(
        ValidationFailure(
          'Enter a number with at most ${balance.info.decimals} decimals',
        ),
      );
    }
    if (amount.isZero) {
      return const Err(ValidationFailure('Amount must be greater than zero'));
    }
    if (amount > balance.amount) {
      return const Err(ValidationFailure('Amount is more than your balance'));
    }

    final fee = await _repository.estimateTransferFee(
      from: from,
      recipient: to,
      amount: amount,
    );
    return fee.when(
      ok: (fee) => Ok(
        TransferDraft(
          from: from,
          recipient: to,
          amount: amount,
          symbol: balance.info.symbol,
          estimatedFee: fee,
        ),
      ),
      err: Err.new,
    );
  }
}
