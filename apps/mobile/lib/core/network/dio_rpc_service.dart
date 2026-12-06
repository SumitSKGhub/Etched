import 'package:dio/dio.dart';
import 'package:web3dart/json_rpc.dart';

/// web3dart's [RpcService] on top of Dio, so we do not need the `http`
/// package and get Dio's timeouts. Sends JSON-RPC 2.0 requests to [url].
class DioRpcService extends RpcService {
  DioRpcService(super.url, this._dio);

  final Dio _dio;
  int _nextId = 1;

  @override
  Future<RPCResponse> call(String function, [List<dynamic>? params]) async {
    final response = await _dio.post<Map<String, dynamic>>(
      url,
      data: {
        'jsonrpc': '2.0',
        'method': function,
        'params': params ?? <dynamic>[],
        'id': _nextId++,
      },
      options: Options(
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ),
    );

    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty RPC response');
    }

    final error = data['error'];
    if (error is Map<String, dynamic>) {
      throw RPCError(
        error['code'] as int? ?? -1,
        error['message'] as String? ?? 'Unknown RPC error',
        error['data'],
      );
    }

    return RPCResponse(data['id'] as int? ?? 0, data['result']);
  }
}
