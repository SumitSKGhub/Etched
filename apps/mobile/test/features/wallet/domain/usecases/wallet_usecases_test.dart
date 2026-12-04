import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';
import 'package:etched/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:etched/features/wallet/domain/usecases/connect_wallet.dart';
import 'package:etched/features/wallet/domain/usecases/disconnect_wallet.dart';
import 'package:etched/features/wallet/domain/usecases/restore_wallet_session.dart';
import 'package:etched/features/wallet/domain/usecases/watch_wallet_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockWalletRepository extends Mock implements WalletRepository {}

void main() {
  late MockWalletRepository repository;

  const session = WalletSession(address: '0xabc', chainId: 11155111);

  setUp(() => repository = MockWalletRepository());

  group('ConnectWallet', () {
    test('returns the session from the repository', () async {
      when(() => repository.connect())
          .thenAnswer((_) async => const Ok(session));

      final result = await ConnectWallet(repository)();

      expect(result, isA<Ok<WalletSession>>());
      expect((result as Ok<WalletSession>).value, session);
      verify(() => repository.connect()).called(1);
    });

    test('passes a failure through unchanged', () async {
      when(() => repository.connect())
          .thenAnswer((_) async => const Err(WalletFailure('user rejected')));

      final result = await ConnectWallet(repository)();

      expect(
        (result as Err<WalletSession>).failure,
        const WalletFailure('user rejected'),
      );
    });
  });

  test('DisconnectWallet delegates to the repository', () async {
    when(() => repository.disconnect())
        .thenAnswer((_) async => const Ok<void>(null));

    final result = await DisconnectWallet(repository)();

    expect(result, isA<Ok<void>>());
    verify(() => repository.disconnect()).called(1);
  });

  test('RestoreWalletSession returns null when nothing is saved', () async {
    when(() => repository.restoreSession())
        .thenAnswer((_) async => const Ok<WalletSession?>(null));

    final result = await RestoreWalletSession(repository)();

    expect((result as Ok<WalletSession?>).value, isNull);
  });

  test('WatchWalletSession exposes the repository stream', () {
    when(() => repository.sessionChanges)
        .thenAnswer((_) => Stream.value(session));

    expect(WatchWalletSession(repository)(), emits(session));
  });
}
