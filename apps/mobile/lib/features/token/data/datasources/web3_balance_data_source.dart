import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

import 'balance_data_source.dart';

class Web3BalanceDataSource implements BalanceDataSource {
  const Web3BalanceDataSource(this._client);

  final Web3Client _client;

  @override
  Future<BigInt> getBalanceWei(String address) async {
    final amount = await _client.getBalance(EthereumAddress.fromHex(address));
    return amount.getInWei;
  }
}
