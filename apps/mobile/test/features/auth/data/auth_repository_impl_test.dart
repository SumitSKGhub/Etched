import 'package:dio/dio.dart';
import 'package:etched/core/error/failure.dart';
import 'package:etched/core/result/result.dart';
import 'package:etched/core/security/token_store.dart';
import 'package:etched/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:etched/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:etched/features/auth/domain/entities/auth_session.dart';
import 'package:etched/features/auth/domain/siwe_message_builder.dart';
import 'package:etched/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRemote extends Mock implements AuthRemoteDataSource {}

class MockTokenStore extends Mock implements TokenStore {}

class MockWallet extends Mock implements WalletRepository {}

const address = '0xD0c3D1FaCCa4Aed6B0000000000000000000Aed6B';
const signature = '0xsig';

DioException httpError(int? status, [Object? body]) => DioException(
  requestOptions: RequestOptions(),
  response: status == null
      ? null
      : Response(
          requestOptions: RequestOptions(),
          statusCode: status,
          data: body,
        ),
);

void main() {
  late MockRemote remote;
  late MockTokenStore tokens;
  late MockWallet wallet;
  late AuthRepositoryImpl repo;

  setUp(() {
    remote = MockRemote();
    tokens = MockTokenStore();
    wallet = MockWallet();
    repo = AuthRepositoryImpl(
      remote: remote,
      tokenStore: tokens,
      wallet: wallet,
      messageBuilder: const SiweMessageBuilder(
        domain: 'localhost',
        uri: 'http://localhost:3000',
      ),
      now: () => DateTime.utc(2026, 12, 6, 12),
    );
    when(() => tokens.write(any())).thenAnswer((_) async {});
    when(() => tokens.delete()).thenAnswer((_) async {});
  });

  group('signIn', () {
    test(
      'nonce -> wallet signs the message -> verify -> token saved',
      () async {
        when(() => remote.fetchNonce())
            .thenAnswer((_) async => 'nonce12345678');
        when(() => wallet.signMessage(any()))
            .thenAnswer((_) async => const Ok(signature));
        when(
          () => remote.verify(
            message: any(named: 'message'),
            signature: signature,
          ),
        ).thenAnswer((_) async => 'jwt-token');

        final result = await repo.signIn(address: address, chainId: 11155111);

        expect(
          (result as Ok<AuthSession>).value,
          const AuthSession(address: address, token: 'jwt-token'),
        );
        verify(() => tokens.write('jwt-token')).called(1);

        // The very same text that was signed is what the server receives.
        final signed =
            verify(() => wallet.signMessage(captureAny())).captured.single
                as String;
        expect(signed, contains('Nonce: nonce12345678'));
        expect(signed, contains(address));
        expect(signed, contains('Chain ID: 11155111'));
        verify(() => remote.verify(message: signed, signature: signature))
            .called(1);
      },
    );

    test(
      'user rejects in wallet: failure passed on, nothing sent or stored',
      () async {
        when(() => remote.fetchNonce())
            .thenAnswer((_) async => 'nonce12345678');
        when(() => wallet.signMessage(any())).thenAnswer(
          (_) async => const Err(WalletFailure('Request rejected in wallet')),
        );

        final result = await repo.signIn(address: address, chainId: 11155111);

        expect(
          (result as Err<AuthSession>).failure,
          const WalletFailure('Request rejected in wallet'),
        );
        verifyNever(
          () => remote.verify(
            message: any(named: 'message'),
            signature: any(named: 'signature'),
          ),
        );
        verifyNever(() => tokens.write(any()));
      },
    );

    test(
      'server rejects (401): AuthFailure with the server message, no token',
      () async {
        when(() => remote.fetchNonce())
            .thenAnswer((_) async => 'nonce12345678');
        when(() => wallet.signMessage(any()))
            .thenAnswer((_) async => const Ok(signature));
        when(
          () => remote.verify(
            message: any(named: 'message'),
            signature: any(named: 'signature'),
          ),
        ).thenThrow(httpError(401, {'message': 'Invalid or expired nonce'}));

        final result = await repo.signIn(address: address, chainId: 11155111);

        expect(
          (result as Err<AuthSession>).failure,
          const AuthFailure('Invalid or expired nonce'),
        );
        verifyNever(() => tokens.write(any()));
      },
    );

    test('server unreachable: NetworkFailure, wallet never asked', () async {
      when(() => remote.fetchNonce()).thenThrow(httpError(null));

      final result = await repo.signIn(address: address, chainId: 11155111);

      expect((result as Err<AuthSession>).failure, isA<NetworkFailure>());
      verifyNever(() => wallet.signMessage(any()));
    });

    test('server 500 is a NetworkFailure, not a rejection', () async {
      when(() => remote.fetchNonce()).thenThrow(httpError(500));

      final result = await repo.signIn(address: address, chainId: 11155111);

      expect((result as Err<AuthSession>).failure, isA<NetworkFailure>());
    });
  });

  group('restoreSession', () {
    test('no saved token: Ok(null) without calling the server', () async {
      when(() => tokens.read()).thenAnswer((_) async => null);

      final result = await repo.restoreSession();

      expect((result as Ok<AuthSession?>).value, isNull);
      verifyNever(() => remote.fetchMe(any()));
    });

    test('valid token: session with the address the server reports', () async {
      when(() => tokens.read()).thenAnswer((_) async => 'jwt');
      when(() => remote.fetchMe('jwt')).thenAnswer((_) async => address);

      final result = await repo.restoreSession();

      expect(
        (result as Ok<AuthSession?>).value,
        const AuthSession(address: address, token: 'jwt'),
      );
    });

    test('expired token (401): deleted, Ok(null)', () async {
      when(() => tokens.read()).thenAnswer((_) async => 'jwt');
      when(() => remote.fetchMe(any())).thenThrow(httpError(401));

      final result = await repo.restoreSession();

      expect((result as Ok<AuthSession?>).value, isNull);
      verify(() => tokens.delete()).called(1);
    });

    test('offline: Err, token kept for the next start', () async {
      when(() => tokens.read()).thenAnswer((_) async => 'jwt');
      when(() => remote.fetchMe(any())).thenThrow(httpError(null));

      final result = await repo.restoreSession();

      expect((result as Err<AuthSession?>).failure, isA<NetworkFailure>());
      verifyNever(() => tokens.delete());
    });
  });

  test('signOut deletes the token', () async {
    final result = await repo.signOut();

    expect(result, isA<Ok<void>>());
    verify(() => tokens.delete()).called(1);
  });

  test('signOut reports a storage failure', () async {
    when(() => tokens.delete()).thenThrow(Exception('keystore'));

    final result = await repo.signOut();

    expect((result as Err<void>).failure, isA<StorageFailure>());
  });
}
