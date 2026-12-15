import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../utils/app_logger.dart';

final _publicAuthPath = RegExp(r'/(login|register)/?$');

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api'));

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          if (!_publicAuthPath.hasMatch(options.uri.path)) {
            final auth = await ref.read(authProvider.future);
            final token = auth.token;
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        } catch (error, stackTrace) {
          handler.reject(
            DioException(
              requestOptions: options,
              error: error,
              stackTrace: stackTrace,
            ),
            true,
          );
        }
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onResponse: (response, handler) {
        _logResult(response.requestOptions, response.statusCode);
        handler.next(response);
      },
      onError: (error, handler) async {
        _logResult(error.requestOptions, error.response?.statusCode);
        if (error.response?.statusCode == 401) {
          try {
            await ref.read(authProvider.notifier).logout();
          } catch (_) {
            AppLogger.log('Dio: تعذّر إكمال تسجيل الخروج');
          }
        }
        handler.next(error);
      },
    ),
  );

  ref.onDispose(dio.close);
  return dio;
});

void _logResult(RequestOptions request, int? statusCode) {
  final uri = request.uri;
  final url = Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: uri.path,
  );
  AppLogger.log('${request.method} $url [${statusCode ?? '-'}]');
}
