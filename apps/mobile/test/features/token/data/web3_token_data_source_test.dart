import 'package:etched/features/token/data/datasources/web3_token_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web3dart/json_rpc.dart';
import 'package:web3dart/web3dart.dart';

void main() {
  // Encoding never touches the network.
  final source = Web3TokenDataSource(
    client: Web3Client.custom(_UnusedRpc()),
    address: '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
  );

  test('encodeTransfer: selector a9059cbb, padded recipient and amount', () {
    final data = source.encodeTransfer(
      to: '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
      amount: BigInt.from(255),
    );

    // transfer(address,uint256) selector, then 32 bytes each.
    expect(
      data,
      '0xa9059cbb'
      '0000000000000000000000005aaeb6053f3e94c9b9a09f33669435e7ef1beaed'
      '00000000000000000000000000000000000000000000000000000000000000ff',
    );
  });
}

class _UnusedRpc extends RpcService {
  _UnusedRpc() : super('http://unused.invalid');

  @override
  Future<RPCResponse> call(String function, [List<dynamic>? params]) =>
      throw UnimplementedError('no network in this test');
}
