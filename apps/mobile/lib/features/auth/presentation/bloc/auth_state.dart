import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/auth_session.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Not checked yet.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthSignedOut extends AuthState {
  const AuthSignedOut();
}

/// Waiting for the server and for the user to approve in the wallet.
final class AuthSigningIn extends AuthState {
  const AuthSigningIn();
}

final class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.session);

  final AuthSession session;

  @override
  List<Object?> get props => [session];
}

final class AuthError extends AuthState {
  const AuthError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
