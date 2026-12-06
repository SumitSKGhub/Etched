import 'package:dio/dio.dart';

/// Talks to our NestJS API. Throws [DioException] on HTTP/network errors; the
/// repository maps those to Failures.
abstract interface class AuthRemoteDataSource {
  Future<String> fetchNonce();

  /// Returns the JWT.
  Future<String> verify({required String message, required String signature});

  /// Returns the wallet address the token belongs to.
  Future<String> fetchMe(String token);
}

class DioAuthRemoteDataSource implements AuthRemoteDataSource {
  const DioAuthRemoteDataSource(this._dio);

  /// Dio with `baseUrl` set to the API.
  final Dio _dio;

  @override
  Future<String> fetchNonce() async {
    final response = await _dio.post<Map<String, dynamic>>('/auth/nonce');
    return _string(response.data, 'nonce');
  }

  @override
  Future<String> verify({
    required String message,
    required String signature,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/verify',
      data: {'message': message, 'signature': signature},
    );
    return _string(response.data, 'token');
  }

  @override
  Future<String> fetchMe(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return _string(response.data, 'address');
  }

  String _string(Map<String, dynamic>? body, String key) {
    final value = body?[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('API response is missing "$key"');
  }
}
