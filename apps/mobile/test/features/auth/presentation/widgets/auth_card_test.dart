import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/auth/domain/entities/auth_session.dart';
import 'package:etched/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:etched/features/auth/presentation/bloc/auth_event.dart';
import 'package:etched/features/auth/presentation/bloc/auth_state.dart';
import 'package:etched/features/auth/presentation/widgets/auth_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

const wallet = '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B';

void main() {
  late MockAuthBloc bloc;

  setUpAll(() => registerFallbackValue(const AuthStarted()));
  setUp(() => bloc = MockAuthBloc());

  Future<void> pump(WidgetTester tester, AuthState state) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<AuthBloc>.value(
            value: bloc,
            child: const AuthCard(address: wallet, chainId: 11155111),
          ),
        ),
      ),
    );
  }

  testWidgets('signed out: button dispatches sign-in for this wallet', (
    tester,
  ) async {
    await pump(tester, const AuthSignedOut());

    await tester.tap(find.text('Sign in with Ethereum'));

    verify(
      () => bloc.add(
        const AuthSignInRequested(address: wallet, chainId: 11155111),
      ),
    ).called(1);
  });

  testWidgets('signing in: spinner and hint, no button', (tester) async {
    await pump(tester, const AuthSigningIn());

    expect(find.textContaining('Approve the signature'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('signed in as this wallet: shows status and Sign out', (
    tester,
  ) async {
    await pump(
      tester,
      const AuthSignedIn(AuthSession(address: wallet, token: 'jwt')),
    );

    expect(find.textContaining('Signed in as'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    verify(() => bloc.add(const AuthSignOutRequested())).called(1);
  });

  testWidgets('login saved for a DIFFERENT wallet is not shown as signed in', (
    tester,
  ) async {
    await pump(
      tester,
      const AuthSignedIn(
        AuthSession(
          address: '0x1111111111111111111111111111111111111111',
          token: 'jwt',
        ),
      ),
    );

    expect(find.text('Sign in with Ethereum'), findsOneWidget);
    expect(find.textContaining('Signed in as'), findsNothing);
  });

  testWidgets('error: message shown next to the button', (tester) async {
    await pump(
      tester,
      const AuthError(WalletFailure('Request rejected in wallet')),
    );

    expect(find.text('Request rejected in wallet'), findsOneWidget);
    expect(find.text('Sign in with Ethereum'), findsOneWidget);
  });
}
