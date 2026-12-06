import '../../../../core/chain/transaction_status.dart';
import '../../../../core/result/result.dart';
import '../entities/eth_balance.dart';
import '../entities/token_amount.dart';
import '../entities/token_balance.dart';

abstract interface class TokenRepository {
  Future<Result<TokenBalance>> getBalance(String owner);

  /// Estimated network fee, in ETH, for sending [amount] to [recipient].
  /// Fails with a ValidationFailure if the recipient is not a valid address.
  Future<Result<EthBalance>> estimateTransferFee({
    required String from,
    required String recipient,
    required TokenAmount amount,
  });

  /// Asks the wallet to sign and send the transfer. Returns the tx hash.
  Future<Result<String>> sendToken({
    required String recipient,
    required TokenAmount amount,
  });

  Future<Result<TransactionStatus>> waitForConfirmation(String transactionHash);
}
