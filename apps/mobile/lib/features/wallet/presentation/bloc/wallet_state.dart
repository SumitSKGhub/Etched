import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/wallet_session.dart';

sealed class WalletState extends Equatable {
  const WalletState();

  @override
  List<Object> get props => [];
}

final class WalletInitial extends WalletState {
  const WalletInitial();
}

final class WalletConnecting extends WalletState {
  const WalletConnecting();
}

final class WalletConnected extends WalletState {
  const WalletConnected(this.session);

  final WalletSession session;

  @override
  List<Object> get props => [session];
}

final class WalletWrongNetwork extends WalletState {
  const WalletWrongNetwork(this.session);

  final WalletSession session;

  @override
  List<Object> get props => [session];
}

final class WalletDisconnected extends WalletState {
  const WalletDisconnected();
}

final class WalletError extends WalletState {
  const WalletError(this.failure);

  final Failure failure;

  @override
  List<Object> get props => [failure];
}
