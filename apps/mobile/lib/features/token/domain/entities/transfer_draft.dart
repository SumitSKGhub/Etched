import 'package:equatable/equatable.dart';

import 'eth_balance.dart';
import 'token_amount.dart';

/// A validated transfer waiting for the user's confirmation.
class TransferDraft extends Equatable {
  const TransferDraft({
    required this.from,
    required this.recipient,
    required this.amount,
    required this.symbol,
    required this.estimatedFee,
  });

  /// The sending wallet address.
  final String from;
  final String recipient;
  final TokenAmount amount;
  final String symbol;

  /// Network fee in ETH (wei inside). An estimate: the real fee can differ.
  final EthBalance estimatedFee;

  @override
  List<Object?> get props => [from, recipient, amount, symbol, estimatedFee];
}
