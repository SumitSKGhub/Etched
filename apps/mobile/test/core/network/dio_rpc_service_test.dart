import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:etched/core/network/dio_rpc_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web3dart/json_rpc.dart';

/// Answers every request with [body] and records what was sent.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.body);

  final Map<String, dynamic> body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  DioRpcService serviceFor(FakeAdapter adapter) =>
      DioRpcService('https://rpc.test', Dio()..httpClientAdapter = adapter);

  test('sends a JSON-RPC 2.0 request and returns the result', () async {
    final adapter = FakeAdapter({'jsonrpc': '2.0', 'id': 1, 'result': '0x10'});

    final response = await serviceFor(adapter)
        .call('eth_getBalance', ['0xabc', 'latest']);

    expect(response.result, '0x10');
    final sent = adapter.lastRequest!.data as Map<String, dynamic>;
    expect(sent['jsonrpc'], '2.0');
    expect(sent['method'], 'eth_getBalance');
    expect(sent['params'], ['0xabc', 'latest']);
  });

  test('throws RPCError when the node returns an error object', () async {
    final adapter = FakeAdapter({
      'jsonrpc': '2.0',
      'id': 1,
      'error': {'code': -32000, 'message': 'boom'},
    });

    await expectLater(
      serviceFor(adapter).call('eth_call'),
      throwsA(
        isA<RPCError>()
            .having((e) => e.errorCode, 'code', -32000)
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });

  test('request ids increase per call', () async {
    final adapter = FakeAdapter({'jsonrpc': '2.0', 'id': 1, 'result': '0x0'});
    final service = serviceFor(adapter);

    await service.call('a');
    final first = (adapter.lastRequest!.data as Map)['id'];
    await service.call('b');
    final second = (adapter.lastRequest!.data as Map)['id'];

    expect(second, (first as int) + 1);
  });
}
