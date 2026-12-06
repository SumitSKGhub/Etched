import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/restore_auth_session.dart';
import '../../domain/usecases/sign_in_with_ethereum.dart';
import '../../domain/usecases/sign_out.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._signIn,
    required this._restoreSession,
    required this._signOut,
  }) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    // droppable: a second tap while the wallet prompt is open is ignored, so
    // we never ask for two signatures at once.
    on<AuthSignInRequested>(_onSignInRequested, transformer: droppable());
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final SignInWithEthereum _signIn;
  final RestoreAuthSession _restoreSession;
  final SignOut _signOut;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final result = await _restoreSession();
    emit(
      result.when(
        ok: (session) =>
            session == null ? const AuthSignedOut() : AuthSignedIn(session),
        // Offline at startup: not an error worth showing, just not signed in.
        // The token stays on the device for the next start.
        err: (_) => const AuthSignedOut(),
      ),
    );
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSigningIn());
    final result = await _signIn(
      address: event.address,
      chainId: event.chainId,
    );
    emit(result.when(ok: AuthSignedIn.new, err: AuthError.new));
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _signOut();
    emit(const AuthSignedOut());
  }
}
