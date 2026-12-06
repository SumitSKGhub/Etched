import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_bloc.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_event.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_state.dart';
import 'package:etched/features/token/presentation/widgets/token_balance_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBloc2 extends MockBloc<TokenBalanceEvent, TokenBalanceState>
    implements TokenBalanceBloc {}

TokenBalance bal(String tokens) => TokenBalance(
  info: const TokenInfo(symbol: 'ETCH', decimals: 18),
  amount: TokenAmount.parse(tokens, 18)!,
);

void main() {
  late MockBloc2 bloc;
  TokenBalanceLoaded? sent;

  setUpAll(() => registerFallbackValue(const TokenBalanceCleared()));
  setUp(() {
    bloc = MockBloc2();
    sent = null;
  });

  Future<void> pump(
    WidgetTester tester,
    TokenBalanceState state, {
    bool sendEnabled = true,
  }) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<TokenBalanceBloc>.value(
            value: bloc,
            child: TokenBalanceCard(
              address: '0xabc',
              sendEnabled: sendEnabled,
              onSend: (l) => sent = l,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('loading', (tester) async {
    await pump(tester, const TokenBalanceLoading());
    expect(find.textContaining('Loading token balance'), findsOneWidget);
  });

  testWidgets('send switched off remotely: Send is disabled', (tester) async {
    await pump(tester, TokenBalanceLoaded(bal('1000000')), sendEnabled: false);

    await tester.tap(find.text('Send'), warnIfMissed: false);
    expect(sent, isNull);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('loaded: shows amount and symbol, Send passes the balance on', (
    tester,
  ) async {
    await pump(tester, TokenBalanceLoaded(bal('1000000')));

    expect(find.text('1000000 ETCH'), findsOneWidget);
    await tester.tap(find.text('Send'));
    expect(sent?.balance, bal('1000000'));
  });

  testWidgets('zero balance: Send is disabled', (tester) async {
    await pump(tester, TokenBalanceLoaded(bal('0')));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('error: message and Retry re-requests', (tester) async {
    await pump(tester, const TokenBalanceError(NetworkFailure('offline')));

    expect(find.text('offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    verify(() => bloc.add(const TokenBalanceRequested('0xabc'))).called(1);
  });
}
