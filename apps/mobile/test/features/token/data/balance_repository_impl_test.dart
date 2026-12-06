import 'package:dio/dio.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/token/data/datasources/balance_data_source.dart';
import 'package:etched/features/token/data/repositories/balance_repository_impl.dart';
import 'package:etched/features/token/domain/entities/eth_balance.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web3dart/json_rpc.dart';

class MockBalanceDataSource extends Mock implements BalanceDataSource {}

void main() {
  late MockBalanceDataSource dataSource;
  late BalanceRepositoryImpl repository;

  setUp(() {
    dataSource = MockBalanceDataSource();
    repository = BalanceRepositoryImpl(dataSource);
  });

  Failure failureOf(Result<EthBalance> r) => (r as Err<EthBalance>).failure;

  test('wraps wei in an EthBalance', () async {
    when(() => dataSource.getBalanceWei('0xa'))
        .thenAnswer((_) async => BigInt.from(42));

    final result = await repository.getEthBalance('0xa');

    expect((result as Ok<EthBalance>).value, EthBalance(BigInt.from(42)));
  });

  test('DioException -> NetworkFailure', () async {
    when(() => dataSource.getBalanceWei(any()))
        .thenThrow(DioException(requestOptions: RequestOptions(path: '/')));

    expect(
      failureOf(await repository.getEthBalance('0xa')),
      const NetworkFailure('Could not reach the network'),
    );
  });

  test('RPCError -> ChainFailure with the node message', () async {
    when(() => dataSource.getBalanceWei(any()))
        .thenThrow(const RPCError(-32000, 'rate limited', null));

    expect(
      failureOf(await repository.getEthBalance('0xa')),
      const ChainFailure('rate limited'),
    );
  });

  test('anything else -> UnknownFailure', () async {
    when(() => dataSource.getBalanceWei(any())).thenThrow(StateError('x'));

    expect(
      failureOf(await repository.getEthBalance('0xa')),
      const UnknownFailure('Could not load balance'),
    );
  });
}
