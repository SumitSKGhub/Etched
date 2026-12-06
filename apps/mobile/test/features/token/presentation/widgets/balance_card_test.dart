import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/presentation/bloc/balance_bloc.dart';
import 'package:etched/features/token/presentation/bloc/balance_event.dart';
import 'package:etched/features/token/presentation/bloc/balance_state.dart';
import 'package:etched/features/token/presentation/widgets/balance_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBalanceBloc extends MockBloc<BalanceEvent, BalanceState>
    implements BalanceBloc {}

void main() {
  late MockBalanceBloc bloc;

  setUpAll(() => registerFallbackValue(const BalanceCleared()));
  setUp(() => bloc = MockBalanceBloc());

  Future<void> pump(WidgetTester tester, BalanceState state) async {
    when(() => bloc.state).thenReturn(state);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<BalanceBloc>.value(
            value: bloc,
            child: const BalanceCard(address: '0xabc'),
          ),
        ),
      ),
    );
  }

  testWidgets('Loading shows progress', (tester) async {
    await pump(tester, const BalanceLoading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Loaded shows ETH amount, not wei', (tester) async {
    final wei = BigInt.parse('50000000000000000'); // 0.05 ETH
    await pump(tester, BalanceLoaded(EthBalance(wei)));

    expect(find.text('0.05 SepoliaETH'), findsOneWidget);
    expect(find.textContaining('50000000000000000'), findsNothing);
  });

  testWidgets('Zero balance shows the empty-state hint', (tester) async {
    await pump(tester, BalanceLoaded(EthBalance(BigInt.zero)));

    expect(find.text('0 SepoliaETH'), findsOneWidget);
    expect(find.textContaining('faucet'), findsOneWidget);
  });

  testWidgets('Error shows the message and Retry re-requests', (tester) async {
    await pump(tester, const BalanceError(NetworkFailure('offline')));

    expect(find.text('offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const BalanceRequested('0xabc'))).called(1);
  });
}
