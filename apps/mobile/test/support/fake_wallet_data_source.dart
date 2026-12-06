import 'package:etched/features/wallet/data/datasources/wallet_data_source.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';

/// A wallet that never has a saved session. Used where a real SDK must not run.
class FakeWalletDataSource implements WalletDataSource {
  @override
  Future<WalletSession> connect() async =>
      const WalletSession(address: '0xaaa', chainId: 11155111);

  @override
  Future<void> disconnect() async {}

  @override
  Future<WalletSession?> restoreSession() async => null;

  @override
  Stream<WalletSession?> get sessionChanges => const Stream.empty();

  @override
  Future<String> signMessage(String message) => throw UnimplementedError();

  @override
  Future<String> sendTransaction({required String to, required String data}) =>
      throw UnimplementedError();
}
