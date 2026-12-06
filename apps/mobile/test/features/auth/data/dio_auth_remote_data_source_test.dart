import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:etched/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with [body] and keeps the last request for checks.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.body);

  final Map<String, dynamic> body;
  late RequestOptions last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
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
  DioAuthRemoteDataSource sourceFor(FakeAdapter adapter) =>
      DioAuthRemoteDataSource(
        Dio(BaseOptions(baseUrl: 'https://api.test'))
          ..httpClientAdapter = adapter,
      );

  test('fetchNonce POSTs /auth/nonce and returns the nonce', () async {
    final adapter = FakeAdapter({'nonce': 'abc12345'});

    final nonce = await sourceFor(adapter).fetchNonce();

    expect(nonce, 'abc12345');
    expect(adapter.last.method, 'POST');
    expect(adapter.last.path, '/auth/nonce');
  });

  test('verify sends message and signature, returns the token', () async {
    final adapter = FakeAdapter({'token': 'jwt-1'});

    final token = await sourceFor(adapter)
        .verify(message: 'msg', signature: '0xsig');

    expect(token, 'jwt-1');
    expect(adapter.last.path, '/auth/verify');
    expect(adapter.last.data, {'message': 'msg', 'signature': '0xsig'});
  });

  test('fetchMe sends the bearer token and returns the address', () async {
    final adapter = FakeAdapter({'address': '0xabc'});

    final address = await sourceFor(adapter).fetchMe('jwt-1');

    expect(address, '0xabc');
    expect(adapter.last.path, '/me');
    expect(adapter.last.headers['Authorization'], 'Bearer jwt-1');
  });

  test('a response without the expected field is a FormatException', () {
    final adapter = FakeAdapter({'unexpected': true});

    expect(sourceFor(adapter).fetchNonce(), throwsFormatException);
  });
}
