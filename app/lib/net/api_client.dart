import 'package:dio/dio.dart';

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;
  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Transport only. The Vlog backend returns raw objects/lists, not an envelope.
class ApiClient {
  ApiClient({Dio? dio, String? baseUrl})
    : _dio = dio ?? Dio(),
      _baseUrlOverride = baseUrl;
  final Dio _dio;
  final String? _baseUrlOverride;
  String get _base =>
      '${(_baseUrlOverride ?? AppConfig.apiBaseUrl).replaceFirst(RegExp(r'/+$'), '')}/api/v1';
  Future<T> request<T>(
    String path, {
    String method = 'GET',
    Object? body,
    Map<String, dynamic>? queryParameters,
    Set<int> expected = const {200},
  }) async {
    final response = await _dio.request<Object?>(
      '$_base$path',
      data: body,
      queryParameters: queryParameters,
      options: Options(
        method: method,
        headers: {'Accept': 'application/json'},
        contentType: Headers.jsonContentType,
        validateStatus: (_) => true,
      ),
    );
    return _decode<T>(response, expected);
  }

  Future<T> uploadBytes<T>(
    String path, {
    required List<int> bytes,
    required String contentType,
    String method = 'PUT',
    Set<int> expected = const {200},
  }) async {
    final response = await _dio.request<Object?>(
      '$_base$path',
      data: Stream.fromIterable([bytes]),
      options: Options(
        method: method,
        headers: {
          'Accept': 'application/json',
          'Content-Length': bytes.length,
        },
        contentType: contentType,
        validateStatus: (_) => true,
      ),
    );
    return _decode<T>(response, expected);
  }

  T _decode<T>(Response<Object?> response, Set<int> expected) {
    final status = response.statusCode ?? 0;
    final data = response.data;
    if (!expected.contains(status)) {
      final detail = data is Map
          ? data['detail']
          : data is String
          ? data
          : null;
      throw ApiException(status, detail?.toString() ?? '请求失败 ($status)');
    }
    return data as T;
  }

  void close() => _dio.close(force: true);
}
