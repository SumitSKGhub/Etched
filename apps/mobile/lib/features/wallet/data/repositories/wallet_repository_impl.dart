import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/wallet_session.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_data_source.dart';

class WalletRepositoryImpl implements WalletRepository {
  const WalletRepositoryImpl(this._dataSource);

  final WalletDataSource _dataSource;

  @override
  Future<Result<WalletSession>> connect() => _guard(_dataSource.connect);

  @override
  Future<Result<void>> disconnect() => _guard(_dataSource.disconnect);

  @override
  Future<Result<WalletSession?>> restoreSession() =>
      _guard(_dataSource.restoreSession);

  @override
  Stream<WalletSession?> get sessionChanges => _dataSource.sessionChanges;

  @override
  Future<Result<String>> sendTransaction({
    required String to,
    required String data,
  }) => _guard(() => _dataSource.sendTransaction(to: to, data: data));

  @override
  Future<Result<String>> signMessage(String message) =>
      _guard(() => _dataSource.signMessage(message));

  /// Runs [action] and maps every exception to a [Failure]. This is the
  /// boundary: nothing above the repository sees a raw exception.
  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on WalletConnectionCancelledException {
      return const Err(WalletFailure('Connection cancelled'));
    } on WalletNotInstalledException {
      return const Err(WalletFailure('Wallet app is not installed'));
    } on WalletRequestRejectedException {
      return const Err(WalletFailure('Request rejected in wallet'));
    } on WalletSdkException catch (e) {
      return Err(WalletFailure(e.message));
    } on Object {
      return const Err(UnknownFailure('Unexpected wallet error'));
    }
  }
}
