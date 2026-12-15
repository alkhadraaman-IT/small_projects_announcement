import 'dart:convert';

import 'api_service.dart';

class AuthService {
  static const String baseUrl = ApiService.baseUrl;

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await ApiService().request(
      'POST',
      'login',
      data: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.data ?? '');
    } else if (response.statusCode == 401) {
      // خطأ في المصادقة (بريد أو كلمة سر خاطئة)
      throw Exception('البريد الإلكتروني أو كلمة المرور غير صحيحة');
    } else if (response.statusCode == 403) {
      // حساب محظور
      throw Exception('الحساب محظور. يرجى التواصل مع الدعم');
    } else if (response.statusCode == 404) {
      // البريد غير موجود
      throw Exception('البريد الإلكتروني غير مسجل');
    } else {
      throw Exception('Failed to login');
    }
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int type,
  }) async {
    try {
      final response = await ApiService().request(
        'POST',
        'register',
        data: jsonEncode({
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'type': type,
        }),
      );

      final data = jsonDecode(response.data ?? '');

      if (response.statusCode == 200) {
        return {
          'status': 200,
          'user': data['user'],
          'access_token': data['access_token'],
        };
      } else if (response.statusCode == 422) {
        // أخطاء الفالديشن
        String message = 'حدث خطأ';
        if (data['errors'] != null) {
          if (data['errors']['email'] != null) {
            message = 'البريد الإلكتروني مستخدم مسبقاً';
          } else if (data['errors']['phone'] != null) {
            message = 'رقم الهاتف مستخدم مسبقاً';
          }
        }
        return {'status': 422, 'message': message};
      } else {
        return {
          'status': response.statusCode,
          'message': data['message'] ?? 'خطأ غير معروف',
        };
      }
    } catch (e) {
      return {'status': 500, 'message': 'خطأ في الاتصال: $e'};
    }
  }

  static Future<Map<String, dynamic>> getMe() async {
    final response = await ApiService().request('GET', 'me');

    if (response.statusCode == 200) {
      return jsonDecode(response.data ?? '');
    } else {
      throw Exception('Failed to get user data');
    }
  }
}
