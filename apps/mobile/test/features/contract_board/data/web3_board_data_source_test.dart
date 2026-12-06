import 'dart:convert';

import 'package:etched/core/config/app_config.dart';
import 'package:etched/features/contract_board/data/datasources/web3_board_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web3dart/json_rpc.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  // encodePostMessage never touches the network, so a client that is never
  // called is enough.
  final source = Web3BoardDataSource(
    client: Web3Client.custom(_UnusedRpc()),
    address: AppConfig.messageBoardAddress,
  );

  test('exposes the checksummed contract address', () {
    expect(source.contractAddress, AppConfig.messageBoardAddress);
  });

  test('encodePostMessage starts with the postMessage(string) selector', () {
    // First 4 bytes of keccak256("postMessage(string)").
    expect(source.encodePostMessage('hello'), startsWith('0x6630f88f'));
  });

  test('encodePostMessage embeds the text as hex', () {
    final data = source.encodePostMessage('hello');

    expect(data, contains(bytesToHex(utf8.encode('hello'))));
  });
}

class _UnusedRpc extends RpcService {
  _UnusedRpc() : super('http://unused.invalid');

  @override
  Future<RPCResponse> call(String function, [List<dynamic>? params]) =>
      throw UnimplementedError('no network in this test');
}
