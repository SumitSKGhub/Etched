import 'package:web3dart/web3dart.dart';

import '../../../../core/chain/transaction_status.dart';

/// Asks the chain whether a transaction was mined.
abstract interface class ReceiptDataSource {
  /// `null` while the transaction is not mined yet.
  Future<TransactionStatus?> getStatus(String transactionHash);
}

class Web3ReceiptDataSource implements ReceiptDataSource {
  const Web3ReceiptDataSource(this._client);

  final Web3Client _client;

  @override
  Future<TransactionStatus?> getStatus(String transactionHash) async {
    final receipt = await _client.getTransactionReceipt(transactionHash);
    if (receipt == null) return null;
    return receipt.status == true
        ? TransactionStatus.confirmed
        : TransactionStatus.failed;
  }
}
