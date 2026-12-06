import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/domain/entities/token_amount.dart';
import 'package:etched/features/token/domain/entities/token_balance.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/token/domain/usecases/get_token_balance.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_bloc.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_event.dart';
import 'package:etched/features/token/presentation/bloc/token_balance_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetTokenBalance extends Mock implements GetTokenBalance {}

final balance = TokenBalance(
  info: const TokenInfo(symbol: 'ETCH', decimals: 18),
  amount: TokenAmount.parse('5', 18)!,
);

void main() {
  late MockGetTokenBalance getBalance;
  setUp(() => getBalance = MockGetTokenBalance());

  blocTest<TokenBalanceBloc, TokenBalanceState>(
    'success: Loading then Loaded',
    setUp: () =>
        when(() => getBalance('0xabc')).thenAnswer((_) async => Ok(balance)),
    build: () => TokenBalanceBloc(getTokenBalance: getBalance),
    act: (b) => b.add(const TokenBalanceRequested('0xabc')),
    expect: () => [const TokenBalanceLoading(), TokenBalanceLoaded(balance)],
  );

  blocTest<TokenBalanceBloc, TokenBalanceState>(
    'failure: Loading then Error',
    setUp: () =>
        when(() => getBalance(any()))
            .thenAnswer((_) async => const Err(NetworkFailure('offline'))),
    build: () => TokenBalanceBloc(getTokenBalance: getBalance),
    act: (b) => b.add(const TokenBalanceRequested('0xabc')),
    expect: () => [
      const TokenBalanceLoading(),
      const TokenBalanceError(NetworkFailure('offline')),
    ],
  );

  blocTest<TokenBalanceBloc, TokenBalanceState>(
    'cleared: back to Initial',
    build: () => TokenBalanceBloc(getTokenBalance: getBalance),
    seed: () => TokenBalanceLoaded(balance),
    act: (b) => b.add(const TokenBalanceCleared()),
    expect: () => [const TokenBalanceInitial()],
  );
}
