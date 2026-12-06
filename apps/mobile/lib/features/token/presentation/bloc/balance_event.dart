import 'package:equatable/equatable.dart';

sealed class BalanceEvent extends Equatable {
  const BalanceEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) the balance of [address].
final class BalanceRequested extends BalanceEvent {
  const BalanceRequested(this.address);

  final String address;

  @override
  List<Object?> get props => [address];
}

/// The wallet disconnected: forget the balance.
final class BalanceCleared extends BalanceEvent {
  const BalanceCleared();
}
