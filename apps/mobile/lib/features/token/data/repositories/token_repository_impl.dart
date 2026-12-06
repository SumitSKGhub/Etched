import 'package:dio/dio.dart';
import 'package:wallet/wallet.dart';
import 'package:web3dart/json_rpc.dart';

import '../../../../core/chain/confirmation_poller.dart';
import '../../../../core/chain/transaction_status.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/result/result.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../../domain/entities/eth_balance.dart';
import '../../domain/entities/token_amount.dart';
import '../../domain/entities/token_balance.dart';
import '../../domain/entities/token_info.dart';
import '../../domain/repositories/token_repository.dart';
import '../datasources/token_data_source.dart';

class TokenRepositoryImpl implements TokenRepository {
  TokenRepositoryImpl({
    required this._dataSource,
    required this._wallet,
    this._poller = const ConfirmationPoller(),
  });

  final TokenDataSource _dataSource;
  final WalletRepository _wallet;
  final ConfirmationPoller _poller;

  /// Symbol and decimals never change for a deployed token: read them once.
  TokenInfo? _info;

  Future<TokenInfo> _tokenInfo() async => _info ??= await _dataSource.getInfo();

  @override
  Future<Result<TokenBalance>> getBalance(String owner) async {
    try {
      final info = await _tokenInfo();
      final raw = await _dataSource.balanceOf(owner);
      return Ok(
        TokenBalance(info: info, amount: TokenAmount(raw, info.decimals)),
      );
    } on Object catch (e) {
      return Err(_mapRead(e, 'Could not load token balance'));
    }
  }

  @override
  Future<Result<EthBalance>> estimateTransferFee({
    required String from,
    required String recipient,
    required TokenAmount amount,
  }) async {
    final checked = _checksummed(recipient);
    if (checked == null) {
      return const Err(ValidationFailure('Address checksum is wrong'));
    }
    try {
      final wei = await _dataSource.estimateTransferFeeWei(
        from: from,
        to: checked,
        amount: amount.raw,
      );
      return Ok(EthBalance(wei));
    } on RPCError {
      // Estimating runs the transfer without sending it. If it reverts here,
      // it would revert for real too (no tokens, no ETH for fees...).
      return const Err(
        ChainFailure(
          'This transfer would fail. Check your balance and ETH for fees.',
        ),
      );
    } on Object catch (e) {
      return Err(_mapRead(e, 'Could not estimate the fee'));
    }
  }

  @override
  Future<Result<String>> sendToken({
    required String recipient,
    required TokenAmount amount,
  }) async {
    final checked = _checksummed(recipient);
    if (checked == null) {
      return const Err(ValidationFailure('Address checksum is wrong'));
    }
    final data = _dataSource.encodeTransfer(to: checked, amount: amount.raw);
    return _wallet.sendTransaction(to: _dataSource.contractAddress, data: data);
  }

  @override
  Future<Result<TransactionStatus>> waitForConfirmation(String hash) =>
      _poller.wait(
        hash,
        fetchStatus: _dataSource.getTransactionStatus,
        mapError: (e) => _mapRead(e, 'Could not check the transaction'),
      );

  /// The address in EIP-55 form, or `null` if it is mixed-case with a wrong
  /// checksum (a typo guard). All-lowercase input has no checksum to check.
  String? _checksummed(String address) {
    try {
      return EthereumAddress.fromHex(address, enforceEip55: true).eip55With0x;
    } on Object {
      return null;
    }
  }

  Failure _mapRead(Object e, String fallback) => switch (e) {
    DioException() => const NetworkFailure('Could not reach the network'),
    RPCError(:final message) => ChainFailure(message),
    _ => UnknownFailure(fallback),
  };
}
