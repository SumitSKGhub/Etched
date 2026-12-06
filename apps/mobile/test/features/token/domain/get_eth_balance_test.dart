import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:etched/features/token/domain/repositories/balance_repository.dart';
import 'package:etched/features/token/domain/usecases/get_eth_balance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBalanceRepository extends Mock implements BalanceRepository {}

void main() {
  late MockBalanceRepository repository;
  late GetEthBalance useCase;

  const address = '0xbe67Ff625Fe6319d17ed12D6Dc39eE3b7aB7D7a5';

  setUp(() {
    repository = MockBalanceRepository();
    useCase = GetEthBalance(repository);
  });

  test('valid address returns the repository balance', () async {
    final balance = EthBalance(BigInt.from(5));
    when(() => repository.getEthBalance(address))
        .thenAnswer((_) async => Ok(balance));

    final result = await useCase(address);

    expect((result as Ok<EthBalance>).value, balance);
  });

  for (final bad in [
    '',
    '0x123',
    'be67Ff625Fe6319d17ed12D6Dc39eE3b7aB7D7a5',
    '0xZZ67Ff625Fe6319d17ed12D6Dc39eE3b7aB7D7a5',
  ]) {
    test(
      'rejects malformed address "$bad" without calling the network',
      () async {
        final result = await useCase(bad);

        expect(
          (result as Err<EthBalance>).failure,
          const ValidationFailure('Invalid wallet address'),
        );
        verifyNever(() => repository.getEthBalance(any()));
      },
    );
  }

  test('passes repository failures through', () async {
    when(() => repository.getEthBalance(address))
        .thenAnswer((_) async => const Err(NetworkFailure('offline')));

    final result = await useCase(address);

    expect(
      (result as Err<EthBalance>).failure,
      const NetworkFailure('offline'),
    );
  });
}
