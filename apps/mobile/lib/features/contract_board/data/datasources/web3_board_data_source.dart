import 'package:wallet/wallet.dart';
import 'package:web3dart/web3dart.dart';

import '../../domain/entities/board_message.dart';
import '../../../../core/chain/transaction_status.dart';
import '../message_board_abi.dart';
import 'board_data_source.dart';

/// [BoardDataSource] using web3dart. Reads go straight to the RPC node; for
/// writes it only builds call data, the wallet signs and sends.
class Web3BoardDataSource implements BoardDataSource {
  Web3BoardDataSource({required this._client, required String address})
    : _contract = DeployedContract(
        ContractAbi.fromJson(messageBoardAbiJson, 'MessageBoard'),
        EthereumAddress.fromHex(address),
      );

  final Web3Client _client;
  final DeployedContract _contract;

  @override
  String get contractAddress => _contract.address.eip55With0x;

  @override
  Future<int> getMessageCount() async {
    final result = await _client.call(
      contract: _contract,
      function: _contract.function('messageCount'),
      params: const [],
    );
    return (result.first as BigInt).toInt();
  }

  @override
  Future<List<BoardMessage>> getMessages({
    required int offset,
    required int limit,
  }) async {
    final result = await _client.call(
      contract: _contract,
      function: _contract.function('getMessages'),
      params: [BigInt.from(offset), BigInt.from(limit)],
    );
    final page = result.first as List<dynamic>;
    return [
      for (var i = 0; i < page.length; i++)
        _toMessage(offset + i, page[i] as List<dynamic>),
    ];
  }

  // Tuple order from the ABI: (author, text, timestamp).
  BoardMessage _toMessage(int id, List<dynamic> tuple) => BoardMessage(
    id: id,
    author: (tuple[0] as EthereumAddress).eip55With0x,
    text: tuple[1] as String,
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      (tuple[2] as BigInt).toInt() * 1000,
    ),
  );

  @override
  String encodePostMessage(String text) {
    final bytes = _contract.function('postMessage').encodeCall([text]);
    return bytesToHex(bytes, include0x: true);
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
