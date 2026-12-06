import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// App opened: look for a login saved on this device.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// The user tapped "Sign in" with [address] on [chainId].
final class AuthSignInRequested extends AuthEvent {
  const AuthSignInRequested({required this.address, required this.chainId});

  final String address;
  final int chainId;

  @override
  List<Object?> get props => [address, chainId];
}

/// The user tapped "Sign out", or the wallet disconnected.
final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
