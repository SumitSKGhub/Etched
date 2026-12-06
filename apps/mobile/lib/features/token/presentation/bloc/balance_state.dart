import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/eth_balance.dart';

sealed class BalanceState extends Equatable {
  const BalanceState();

  @override
  List<Object?> get props => [];
}

final class BalanceInitial extends BalanceState {
  const BalanceInitial();
}

final class BalanceLoading extends BalanceState {
  const BalanceLoading();
}

final class BalanceLoaded extends BalanceState {
  const BalanceLoaded(this.balance);

  final EthBalance balance;

  @override
  List<Object?> get props => [balance];
}

final class BalanceError extends BalanceState {
  const BalanceError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
