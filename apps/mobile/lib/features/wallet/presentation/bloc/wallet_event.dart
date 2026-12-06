import 'package:equatable/equatable.dart';

import '../../domain/entities/wallet_session.dart';

sealed class WalletEvent extends Equatable {
  const WalletEvent();

  @override
  List<Object?> get props => [];
}

/// App started: restore a saved session and begin listening for changes.
final class WalletStarted extends WalletEvent {
  const WalletStarted();
}

/// The user tapped "Connect wallet".
final class WalletConnectRequested extends WalletEvent {
  const WalletConnectRequested();
}

/// The user tapped "Disconnect".
final class WalletDisconnectRequested extends WalletEvent {
  const WalletDisconnectRequested();
}

/// The wallet side changed (chain switched, disconnected, session expired).
/// `null` means there is no session any more.
final class WalletSessionChanged extends WalletEvent {
  const WalletSessionChanged(this.session);

  final WalletSession? session;

  @override
  List<Object?> get props => [session];
}
