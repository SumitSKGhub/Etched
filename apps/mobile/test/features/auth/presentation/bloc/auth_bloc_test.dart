import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/auth/domain/entities/auth_session.dart';
import 'package:etched/features/auth/domain/usecases/restore_auth_session.dart';
import 'package:etched/features/auth/domain/usecases/sign_in_with_ethereum.dart';
import 'package:etched/features/auth/domain/usecases/sign_out.dart';
import 'package:etched/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:etched/features/auth/presentation/bloc/auth_event.dart';
import 'package:etched/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockSignIn extends Mock implements SignInWithEthereum {}

class MockRestore extends Mock implements RestoreAuthSession {}

class MockSignOut extends Mock implements SignOut {}

const session = AuthSession(address: '0xabc', token: 'jwt');

void main() {
  late MockSignIn signIn;
  late MockRestore restore;
  late MockSignOut signOut;

  setUp(() {
    signIn = MockSignIn();
    restore = MockRestore();
    signOut = MockSignOut();
  });

  AuthBloc build() =>
      AuthBloc(signIn: signIn, restoreSession: restore, signOut: signOut);

  group('AuthStarted', () {
    blocTest<AuthBloc, AuthState>(
      'saved login -> AuthSignedIn',
      setUp: () =>
          when(() => restore()).thenAnswer((_) async => const Ok(session)),
      build: build,
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthSignedIn(session)],
    );

    blocTest<AuthBloc, AuthState>(
      'nothing saved -> AuthSignedOut',
      setUp: () =>
          when(() => restore()).thenAnswer((_) async => const Ok(null)),
      build: build,
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthSignedOut()],
    );

    blocTest<AuthBloc, AuthState>(
      'offline at startup -> AuthSignedOut (no error shown)',
      setUp: () =>
          when(() => restore())
              .thenAnswer((_) async => const Err(NetworkFailure('offline'))),
      build: build,
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthSignedOut()],
    );
  });

  group('AuthSignInRequested', () {
    const event = AuthSignInRequested(address: '0xabc', chainId: 11155111);

    blocTest<AuthBloc, AuthState>(
      'success: SigningIn -> SignedIn',
      setUp: () =>
          when(() => signIn(address: '0xabc', chainId: 11155111))
              .thenAnswer((_) async => const Ok(session)),
      build: build,
      act: (b) => b.add(event),
      expect: () => [const AuthSigningIn(), const AuthSignedIn(session)],
    );

    blocTest<AuthBloc, AuthState>(
      'failure: SigningIn -> AuthError',
      setUp: () =>
          when(
            () => signIn(
              address: any(named: 'address'),
              chainId: any(named: 'chainId'),
            ),
          ).thenAnswer(
            (_) async => const Err(WalletFailure('Request rejected in wallet')),
          ),
      build: build,
      act: (b) => b.add(event),
      expect: () => [
        const AuthSigningIn(),
        const AuthError(WalletFailure('Request rejected in wallet')),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'double tap asks for one signature only (droppable)',
      setUp: () =>
          when(
            () => signIn(
              address: any(named: 'address'),
              chainId: any(named: 'chainId'),
            ),
          ).thenAnswer((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return const Ok(session);
          }),
      build: build,
      act: (b) => b
        ..add(event)
        ..add(event),
      wait: const Duration(milliseconds: 60),
      verify: (_) =>
          verify(() => signIn(address: '0xabc', chainId: 11155111)).called(1),
    );
  });

  blocTest<AuthBloc, AuthState>(
    'AuthSignOutRequested clears the login',
    setUp: () => when(() => signOut()).thenAnswer((_) async => const Ok(null)),
    build: build,
    seed: () => const AuthSignedIn(session),
    act: (b) => b.add(const AuthSignOutRequested()),
    expect: () => [const AuthSignedOut()],
    verify: (_) => verify(() => signOut()).called(1),
  );
}
