import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/wallet/data/datasources/wallet_data_source.dart';
import 'package:etched/features/wallet/data/repositories/wallet_repository_impl.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockWalletDataSource extends Mock implements WalletDataSource {}

void main() {
  late MockWalletDataSource dataSource;
  late WalletRepositoryImpl repository;

  const session = WalletSession(address: '0xabc', chainId: 11155111);

  setUp(() {
    dataSource = MockWalletDataSource();
    repository = WalletRepositoryImpl(dataSource);
  });

  group('connect', () {
    test('wraps the session in Ok', () async {
      when(() => dataSource.connect()).thenAnswer((_) async => session);

      final result = await repository.connect();

      expect((result as Ok<WalletSession>).value, session);
    });

    test('maps cancelled to a WalletFailure', () async {
      when(() => dataSource.connect())
          .thenThrow(const WalletConnectionCancelledException());

      final result = await repository.connect();

      expect(
        (result as Err<WalletSession>).failure,
        const WalletFailure('Connection cancelled'),
      );
    });

    test('maps wallet-not-installed to a WalletFailure', () async {
      when(() => dataSource.connect())
          .thenThrow(const WalletNotInstalledException());

      final result = await repository.connect();

      expect(
        (result as Err<WalletSession>).failure,
        const WalletFailure('Wallet app is not installed'),
      );
    });

    test('maps SDK errors to a WalletFailure with the message', () async {
      when(() => dataSource.connect())
          .thenThrow(const WalletSdkException('relay down'));

      final result = await repository.connect();

      expect(
        (result as Err<WalletSession>).failure,
        const WalletFailure('relay down'),
      );
    });

    test('maps anything else to UnknownFailure', () async {
      when(() => dataSource.connect()).thenThrow(StateError('boom'));

      final result = await repository.connect();

      expect(
        (result as Err<WalletSession>).failure,
        const UnknownFailure('Unexpected wallet error'),
      );
    });
  });

  test('restoreSession returns Ok(null) when nothing is saved', () async {
    when(() => dataSource.restoreSession()).thenAnswer((_) async => null);

    final result = await repository.restoreSession();

    expect((result as Ok<WalletSession?>).value, isNull);
  });

  test('disconnect returns Ok on success', () async {
    when(() => dataSource.disconnect()).thenAnswer((_) async {});

    expect(await repository.disconnect(), isA<Ok<void>>());
  });

  test('sessionChanges forwards the data source stream', () {
    when(() => dataSource.sessionChanges)
        .thenAnswer((_) => Stream.value(session));

    expect(repository.sessionChanges, emits(session));
  });

  group('sendTransaction', () {
    test('returns the transaction hash', () async {
      when(() => dataSource.sendTransaction(to: '0xto', data: '0xdata'))
          .thenAnswer((_) async => '0xhash');

      final result = await repository.sendTransaction(
        to: '0xto',
        data: '0xdata',
      );

      expect((result as Ok<String>).value, '0xhash');
    });

    test('user rejection becomes a WalletFailure', () async {
      when(
        () => dataSource.sendTransaction(
          to: any(named: 'to'),
          data: any(named: 'data'),
        ),
      ).thenThrow(const WalletRequestRejectedException());

      final result = await repository.sendTransaction(to: '0xto', data: '0xd');

      expect(
        (result as Err<String>).failure,
        const WalletFailure('Request rejected in wallet'),
      );
    });
  });

  group('signMessage', () {
    test('returns the signature', () async {
      when(() => dataSource.signMessage('hello'))
          .thenAnswer((_) async => '0xsig');

      final result = await repository.signMessage('hello');

      expect((result as Ok<String>).value, '0xsig');
    });

    test('user rejection becomes a WalletFailure', () async {
      when(() => dataSource.signMessage(any()))
          .thenThrow(const WalletRequestRejectedException());

      final result = await repository.signMessage('hello');

      expect(
        (result as Err<String>).failure,
        const WalletFailure('Request rejected in wallet'),
      );
    });
  });
}
