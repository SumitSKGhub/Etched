import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

import '../../../../core/chain/transaction_status.dart';
import '../../domain/entities/token_info.dart';
import '../erc20_abi.dart';
import 'token_data_source.dart';

class Web3TokenDataSource implements TokenDataSource {
  Web3TokenDataSource({required this._client, required String address})
    : _contract = DeployedContract(
        ContractAbi.fromJson(erc20AbiJson, 'ERC20'),
        EthereumAddress.fromHex(address),
      );

  final Web3Client _client;
  final DeployedContract _contract;

  @override
  String get contractAddress => _contract.address.eip55With0x;

  Future<List<dynamic>> _call(
    String function, [
    List<dynamic> params = const [],
  ]) => _client.call(
    contract: _contract,
    function: _contract.function(function),
    params: params,
  );

  @override
  Future<TokenInfo> getInfo() async {
    final symbol = (await _call('symbol')).first as String;
    final decimals = (await _call('decimals')).first as BigInt;
    return TokenInfo(symbol: symbol, decimals: decimals.toInt());
  }

  @override
  Future<BigInt> balanceOf(String owner) async {
    final result = await _call('balanceOf', [EthereumAddress.fromHex(owner)]);
    return result.first as BigInt;
  }

  @override
  String encodeTransfer({required String to, required BigInt amount}) {
    final bytes = _contract.function('transfer').encodeCall([
      EthereumAddress.fromHex(to),
      amount,
    ]);
    return bytesToHex(bytes, include0x: true);
  }

  @override
  Future<BigInt> estimateTransferFeeWei({
    required String from,
    required String to,
    required BigInt amount,
  }) async {
    final data = _contract.function('transfer').encodeCall([
      EthereumAddress.fromHex(to),
      amount,
    ]);
    final gas = await _client.estimateGas(
      sender: EthereumAddress.fromHex(from),
      to: _contract.address,
      data: data,
    );
    final price = await _client.getGasPrice();
    return gas * price.getInWei;
  }

  @override
  Future<TransactionStatus?> getTransactionStatus(
    String transactionHash,
  ) async {
    final receipt = await _client.getTransactionReceipt(transactionHash);
    if (receipt == null) return null;
    return receipt.status == true
        ? TransactionStatus.confirmed
        : TransactionStatus.failed;
  }
}
