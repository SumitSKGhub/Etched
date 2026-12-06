import 'package:bloc_test/bloc_test.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/usecases/get_eth_balance.dart';
import 'package:etched/features/token/presentation/bloc/balance_bloc.dart';
import 'package:etched/features/token/presentation/bloc/balance_event.dart';
import 'package:etched/features/token/presentation/bloc/balance_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetEthBalance extends Mock implements GetEthBalance {}

void main() {
  late MockGetEthBalance getBalance;

  final fiveWei = EthBalance(BigInt.from(5));

  setUp(() => getBalance = MockGetEthBalance());

  BalanceBloc build() => BalanceBloc(getEthBalance: getBalance);

  blocTest<BalanceBloc, BalanceState>(
    'success: Loading then Loaded',
    setUp: () =>
        when(() => getBalance('0xa')).thenAnswer((_) async => Ok(fiveWei)),
    build: build,
    act: (bloc) => bloc.add(const BalanceRequested('0xa')),
    expect: () => [const BalanceLoading(), BalanceLoaded(fiveWei)],
  );

  blocTest<BalanceBloc, BalanceState>(
    'failure: Loading then Error',
    setUp: () =>
        when(() => getBalance('0xa'))
            .thenAnswer((_) async => const Err(NetworkFailure('offline'))),
    build: build,
    act: (bloc) => bloc.add(const BalanceRequested('0xa')),
    expect: () => [
      const BalanceLoading(),
      const BalanceError(NetworkFailure('offline')),
    ],
  );

  blocTest<BalanceBloc, BalanceState>(
    'cleared: back to Initial',
    setUp: () =>
        when(() => getBalance('0xa')).thenAnswer((_) async => Ok(fiveWei)),
    build: build,
    act: (bloc) async {
      bloc.add(const BalanceRequested('0xa'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const BalanceCleared());
    },
    expect: () => [
      const BalanceLoading(),
      BalanceLoaded(fiveWei),
      const BalanceInitial(),
    ],
  );

  blocTest<BalanceBloc, BalanceState>(
    'restartable: a newer request wins over a slower older one',
    setUp: () {
      when(() => getBalance('0xold')).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return Ok(EthBalance(BigInt.from(1)));
      });
      when(() => getBalance('0xnew')).thenAnswer((_) async => Ok(fiveWei));
    },
    build: build,
    act: (bloc) async {
      bloc.add(const BalanceRequested('0xold'));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      bloc.add(const BalanceRequested('0xnew'));
    },
    wait: const Duration(milliseconds: 100),
    // The second Loading equals the first, so Bloc emits it only once. What
    // matters: the slow "old" result (1 wei) never appears.
    expect: () => [const BalanceLoading(), BalanceLoaded(fiveWei)],
    verify: (bloc) => expect(bloc.state, BalanceLoaded(fiveWei)),
  );
}
