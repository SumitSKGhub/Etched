import 'package:equatable/equatable.dart';

import 'token_amount.dart';
import 'token_info.dart';

class TokenBalance extends Equatable {
  const TokenBalance({required this.info, required this.amount});

  final TokenInfo info;
  final TokenAmount amount;

  @override
  List<Object?> get props => [info, amount];
}
