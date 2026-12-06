import 'package:equatable/equatable.dart';

sealed class TokenBalanceEvent extends Equatable {
  const TokenBalanceEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) the token balance of [address].
final class TokenBalanceRequested extends TokenBalanceEvent {
  const TokenBalanceRequested(this.address);

  final String address;

  @override
  List<Object?> get props => [address];
}

/// The wallet disconnected: forget the balance.
final class TokenBalanceCleared extends TokenBalanceEvent {
  const TokenBalanceCleared();
}
