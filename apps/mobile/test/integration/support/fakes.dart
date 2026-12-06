import 'package:etched/core/chain/transaction_status.dart';
import 'package:etched/core/security/biometric_gate.dart';
import 'package:etched/core/security/token_store.dart';
import 'package:etched/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:etched/features/contract_board/data/datasources/board_data_source.dart';
import 'package:etched/features/contract_board/domain/entities/board_message.dart';
import 'package:etched/features/history/data/datasources/history_local_data_source.dart';
import 'package:etched/features/history/data/datasources/receipt_data_source.dart';
import 'package:etched/features/history/domain/entities/transaction_record.dart';
import 'package:etched/features/token/data/datasources/balance_data_source.dart';
import 'package:etched/features/token/data/datasources/token_data_source.dart';
import 'package:etched/features/token/domain/entities/token_info.dart';
import 'package:etched/features/wallet/data/datasources/wallet_data_source.dart';
import 'package:etched/features/wallet/domain/entities/wallet_session.dart';

/// A valid EIP-55 address (checksum matters: the app validates recipients).
const walletAddress = '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359';
const recipientAddress = '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed';

/// Pretend blockchain: balances, board messages and mined transactions all
/// live here, so the fake wallet and the fake data sources agree with each
/// other the way a real chain would.
class FakeChain {
  BigInt tokenBalance = BigInt.parse('10000000000000000000'); // 10 tokens
  final BigInt ethBalance = BigInt.parse('1000000000000000000'); // 1 ETH
  final List<BoardMessage> messages = [];
  final Set<String> mined = {};
  int _txCount = 0;

  /// Applies a transaction the way the contract would and returns its hash.
  String apply({required String data, required String from}) {
    final hash = '0x${(++_txCount).toRadixString(16).padLeft(64, '0')}';
    if (data.startsWith('transfer:')) {
      tokenBalance -= BigInt.parse(data.split(':')[2]);
    } else if (data.startsWith('post:')) {
      messages.insert(
        0,
        BoardMessage(
          id: messages.length,
          author: from,
          text: data.substring(5),
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        ),
      );
    }
    mined.add(hash);
    return hash;
  }

  TransactionStatus? statusOf(String hash) =>
      mined.contains(hash) ? TransactionStatus.confirmed : null;
}

/// Wallet that connects instantly on Sepolia and "signs" without a phone.
/// Everything it sends is applied to [chain].
class FakeChainWallet implements WalletDataSource {
  FakeChainWallet(this.chain);

  final FakeChain chain;
  static const _session = WalletSession(
    address: walletAddress,
    chainId: 11155111,
  );

  @override
  Future<WalletSession> connect() async => _session;

  @override
  Future<void> disconnect() async {}

  @override
  Future<WalletSession?> restoreSession() async => null;

  @override
  Stream<WalletSession?> get sessionChanges => const Stream.empty();

  @override
  Future<String> signMessage(String message) async => '0xsignature';

  @override
  Future<String> sendTransaction({
    required String to,
    required String data,
  }) async => chain.apply(data: data, from: walletAddress);
}

class FakeBalanceDataSource implements BalanceDataSource {
  FakeBalanceDataSource(this.chain);

  final FakeChain chain;

  @override
  Future<BigInt> getBalanceWei(String address) async => chain.ethBalance;
}

class FakeTokenDataSource implements TokenDataSource {
  FakeTokenDataSource(this.chain);

  final FakeChain chain;

  @override
  String get contractAddress => '0xToken';

  @override
  Future<TokenInfo> getInfo() async =>
      const TokenInfo(symbol: 'ETCH', decimals: 18);

  @override
  Future<BigInt> balanceOf(String owner) async => chain.tokenBalance;

  @override
  String encodeTransfer({required String to, required BigInt amount}) =>
      'transfer:$to:$amount';

  @override
  Future<BigInt> estimateTransferFeeWei({
    required String from,
    required String to,
    required BigInt amount,
  }) async => BigInt.from(141000) * BigInt.from(1000000000);

  @override
  Future<TransactionStatus?> getTransactionStatus(String hash) async =>
      chain.statusOf(hash);
}

class FakeBoardDataSource implements BoardDataSource {
  FakeBoardDataSource(this.chain);

  final FakeChain chain;

  @override
  String get contractAddress => '0xBoard';

  @override
  Future<int> getMessageCount() async => chain.messages.length;

  @override
  Future<List<BoardMessage>> getMessages({
    required int offset,
    required int limit,
  }) async => List.of(chain.messages);

  @override
  String encodePostMessage(String text) => 'post:$text';

  @override
  Future<TransactionStatus?> getTransactionStatus(String hash) async =>
      chain.statusOf(hash);
}

class FakeReceiptDataSource implements ReceiptDataSource {
  FakeReceiptDataSource(this.chain);

  final FakeChain chain;

  @override
  Future<TransactionStatus?> getStatus(String hash) async =>
      chain.statusOf(hash);
}

/// History in memory, instead of Hive files on disk.
class InMemoryHistoryDataSource implements HistoryLocalDataSource {
  final Map<String, TransactionRecord> _records = {};

  @override
  Future<void> put(TransactionRecord record) async =>
      _records[record.hash.toLowerCase()] = record;

  @override
  Future<List<TransactionRecord>> recordsOf(String owner) async => [
    for (final r in _records.values)
      if (r.owner.toLowerCase() == owner.toLowerCase()) r,
  ];

  @override
  Future<void> updateStatus(String hash, TransactionStatus status) async {
    final key = hash.toLowerCase();
    final record = _records[key];
    if (record != null) _records[key] = record.copyWith(status: status);
  }

  @override
  Future<void> deleteAllOf(String owner) async => _records.removeWhere(
    (_, r) => r.owner.toLowerCase() == owner.toLowerCase(),
  );
}

class FakeAuthRemote implements AuthRemoteDataSource {
  @override
  Future<String> fetchNonce() async => 'abcdefgh12345678';

  @override
  Future<String> verify({
    required String message,
    required String signature,
  }) async => 'fake-jwt';

  @override
  Future<String> fetchMe(String token) async => walletAddress;
}

class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}

/// Owner is always "present".
class ApprovingGate implements BiometricGate {
  @override
  Future<GateResult> authenticate(String reason) async => GateResult.approved;
}
