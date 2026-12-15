import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

import '../core/network/dio_client.dart';
import '../main.dart' show appContainer;
import '../providers/auth_provider.dart';

class ApiService {
  static const String ip_server = 'http://127.0.0.1:8000';
  static const String baseUrl = '$ip_server/api';
  static const String baseUrlImg = '$ip_server/storage/';

  ApiService({
    @Deprecated('client param ignored; Dio interceptor attaches auth')
    http.Client? client,
  });

  Dio get _dio => appContainer.read(dioProvider);

  Future<void> loadTokenFromStorage() async {
    await appContainer.read(authProvider.future);
  }

  Future<String?> getToken() async =>
      (await appContainer.read(authProvider.future)).token;

  Map<String, String> getHeaders() => {'Content-Type': Headers.jsonContentType};

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? queryParams,
  }) async => _handleResponse(
    await request('GET', endpoint, queryParameters: queryParams),
  );

  Future<dynamic> post(String endpoint, dynamic body) async =>
      _handleResponse(await request('POST', endpoint, data: jsonEncode(body)));

  Future<dynamic> patch(String endpoint, dynamic body) async =>
      _handleResponse(await request('PATCH', endpoint, data: jsonEncode(body)));

  Future<dynamic> delete(String endpoint) async =>
      _handleResponse(await request('DELETE', endpoint));

  Future<Response<dynamic>> request(
    String method,
    String endpoint, {
    Object? data,
    Map<String, String>? queryParameters,
  }) async {
    try {
      return await _dio.request<String>(
        '/$endpoint',
        data: data,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          responseType: ResponseType.plain,
          headers: data is FormData ? null : getHeaders(),
        ),
      );
    } on DioException catch (error) {
      // The interceptor sees HTTP errors first. Service methods retain their
      // original status and response-body handling.
      final response = error.response;
      if (response != null) return response;
      rethrow;
    }
  }

  dynamic _handleResponse(Response<dynamic> response) {
    final status = response.statusCode;
    final body = response.data ?? '';
    if (status != null && status >= 200 && status < 300) {
      return body.isEmpty ? null : jsonDecode(body);
    }
    throw Exception('فشل في الطلب: $status, $body');
  }
}
