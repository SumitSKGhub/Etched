import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/token_balance.dart';

sealed class TokenBalanceState extends Equatable {
  const TokenBalanceState();

  @override
  List<Object?> get props => [];
}

final class TokenBalanceInitial extends TokenBalanceState {
  const TokenBalanceInitial();
}

final class TokenBalanceLoading extends TokenBalanceState {
  const TokenBalanceLoading();
}

final class TokenBalanceLoaded extends TokenBalanceState {
  const TokenBalanceLoaded(this.balance);

  final TokenBalance balance;

  @override
  List<Object?> get props => [balance];
}

final class TokenBalanceError extends TokenBalanceState {
  const TokenBalanceError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
