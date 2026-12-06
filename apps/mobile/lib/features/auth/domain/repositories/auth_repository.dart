import '../../../../core/result/result.dart';
import '../entities/auth_session.dart';

abstract interface class AuthRepository {
  /// Full SIWE login for [address] on [chainId]: nonce, wallet signature,
  /// server verification, token saved on the device.
  Future<Result<AuthSession>> signIn({
    required String address,
    required int chainId,
  });

  /// The login saved from a previous run if the server still accepts it,
  /// otherwise `null`.
  Future<Result<AuthSession?>> restoreSession();

  /// Forgets the token on this device.
  Future<Result<void>> signOut();
}
