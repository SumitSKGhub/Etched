import 'package:dio/dio.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/security/token_store.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/siwe_message_builder.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this._remote,
    required this._tokenStore,
    required this._wallet,
    required this._messageBuilder,
    this._now = DateTime.now,
  });

  final AuthRemoteDataSource _remote;
  final TokenStore _tokenStore;
  final WalletRepository _wallet;
  final SiweMessageBuilder _messageBuilder;
  final DateTime Function() _now;

  @override
  Future<Result<AuthSession>> signIn({
    required String address,
    required int chainId,
  }) async {
    try {
      final nonce = await _remote.fetchNonce();

      final message = _messageBuilder.build(
        address: address,
        chainId: chainId,
        nonce: nonce,
        issuedAt: _now(),
      );

      // The wallet shows the message and signs it. Our app never sees a key.
      final signed = await _wallet.signMessage(message);
      final String signature;
      switch (signed) {
        case Ok(:final value):
          signature = value;
        case Err(:final failure):
          return Err(failure);
      }

      final token = await _remote.verify(
        message: message,
        signature: signature,
      );
      await _tokenStore.write(token);
      return Ok(AuthSession(address: address, token: token));
    } on DioException catch (e) {
      return Err(_mapDio(e));
    } on Object {
      return const Err(UnknownFailure('Sign-in failed'));
    }
  }

  @override
  Future<Result<AuthSession?>> restoreSession() async {
    try {
      final token = await _tokenStore.read();
      if (token == null) return const Ok(null);

      try {
        final address = await _remote.fetchMe(token);
        return Ok(AuthSession(address: address, token: token));
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) {
          // Expired or invalid: forget it. Any other error (offline, server
          // down) keeps the token so the next start can try again.
          await _tokenStore.delete();
          return const Ok(null);
        }
        return Err(_mapDio(e));
      }
    } on Object {
      return const Err(StorageFailure('Could not restore the login'));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _tokenStore.delete();
      return const Ok(null);
    } on Object {
      return const Err(StorageFailure('Could not clear the login'));
    }
  }

  Failure _mapDio(DioException e) {
    final status = e.response?.statusCode;
    if (status == null) {
      return const NetworkFailure('Could not reach the server');
    }
    if (status == 401 || status == 400) {
      return AuthFailure(
        _serverMessage(e.response?.data) ?? 'Sign-in rejected',
      );
    }
    return const NetworkFailure('Server error, try again later');
  }

  /// Nest errors look like `{message: "..."}` or `{message: ["...", ...]}`.
  String? _serverMessage(Object? body) {
    if (body is! Map) return null;
    final message = body['message'];
    if (message is String) return message;
    if (message is List && message.isNotEmpty) return message.first.toString();
    return null;
  }
}
