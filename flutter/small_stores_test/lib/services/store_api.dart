import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/storemodel.dart';
import 'api_service.dart';

class StoreApi {
  final ApiService apiService;

  StoreApi({required this.apiService});

  // عرض متجر واحد
  Future<StoreModel> getStore(int id) async {
    final data = await apiService.get('stores/view/$id');
    return StoreModel.fromJson(data);
  }

  // عرض جميع المتاجر
  Future<List<StoreModel>> getStores() async {
    final data = await apiService.get('stores/view');
    return (data as List).map((store) => StoreModel.fromJson(store)).toList();
  }

  // عرض متاجر مستخدم معين
  Future<List<StoreModel>> getStoresUser(int id) async {
    try {
      final response = await apiService.get('stores/view/user/$id');

      if (response is Map<String, dynamic>) {
        if (response['success'] == true) {
          final data = response['data'];
          if (data is List) {
            return data.map((store) => StoreModel.fromJson(store)).toList();
          } else if (data is Map<String, dynamic>) {
            return [StoreModel.fromJson(data)];
          } else {
            throw Exception('تنسيق بيانات غير متوقع في حقل data');
          }
        } else {
          throw Exception(response['message'] ?? 'فشل جلب المتاجر');
        }
      }

      throw Exception('تنسيق استجابة غير متوقع من الخادم');
    } catch (e) {
      print('Error in getStoresUser: $e');
      throw Exception('فشل تحميل المتاجر للمستخدم $id: ${e.toString()}');
    }
  }

  // إضافة متجر جديد
  Future<StoreModel> addStore({
    required int user_id,
    required String store_name,
    required String store_phone,
    required String store_place,
    required int class_id,
    required String store_description,
    int store_state = 1,
    File? store_photo,
    List<int>? storePhotoBytes,
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};

    fields['user_id'] = user_id.toString();
    fields['store_name'] = store_name;
    fields['store_phone'] = store_phone;
    fields['store_place'] = store_place;
    fields['class_id'] = class_id.toString();
    fields['store_description'] = store_description;
    fields['store_state'] = store_state.toString();

    if (store_photo != null) {
      files['store_photo'] = await MultipartFile.fromFile(store_photo.path);
    } else if (storePhotoBytes != null) {
      files['store_photo'] = MultipartFile.fromBytes(
        storePhotoBytes,
        filename: "upload.png",
      );
    }

    final response = await apiService.request(
      'POST',
      'stores/add',
      data: FormData.fromMap({...fields, ...files}),
    );
    final respStr = response.data ?? '';

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonResponse = jsonDecode(respStr);
      return StoreModel.fromJson(jsonResponse['data']);
    } else {
      String errorMessage = "فشل إضافة المتجر";
      try {
        final jsonResponse = jsonDecode(respStr);
        if (jsonResponse is Map) {
          if (jsonResponse.containsKey('message')) {
            errorMessage = jsonResponse['message'];
          }
          if (jsonResponse.containsKey('errors')) {
            final errors = jsonResponse['errors'] as Map<String, dynamic>;
            if (errors.isNotEmpty) {
              errorMessage = errors.values.first[0]; // <-- هنا
            }
          }
        }
      } catch (_) {
        errorMessage = "فشل العملية: ${response.statusMessage}";
      }
      throw Exception(errorMessage);
    }
  }

  // تعديل متجر
  Future<StoreModel> updateStore({
    required int id,
    required String store_name,
    required String store_phone,
    required String store_place,
    required int class_id,
    required String store_description,
    int store_state = 1,
    File? store_photo, // موبايل
    Uint8List? storePhotoBytes, // ويب
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};
    fields['_method'] = 'PATCH';

    fields['store_name'] = store_name;
    fields['store_phone'] = store_phone;
    fields['store_place'] = store_place;
    fields['class_id'] = class_id.toString();
    fields['store_description'] = store_description;
    fields['store_state'] = store_state.toString();

    if (!kIsWeb && store_photo != null) {
      files['store_photo'] = await MultipartFile.fromFile(store_photo.path);
    }

    if (kIsWeb && storePhotoBytes != null) {
      files['store_photo'] = MultipartFile.fromBytes(
        storePhotoBytes,
        filename: "upload.png",
      );
    }

    final response = await apiService.request(
      'POST',
      'stores/update/$id',
      data: FormData.fromMap({...fields, ...files}),
    );
    final respStr = response.data ?? '';

    if (response.statusCode == 200) {
      final Map<String, dynamic> jsonResponse = jsonDecode(respStr);
      return StoreModel.fromJson(jsonResponse['data']);
    } else if (response.statusCode == 422) {
      final Map<String, dynamic> jsonResponse = jsonDecode(respStr);
      final firstError = jsonResponse['errors'].values.first[0];
      throw Exception(firstError);
    } else {
      throw Exception("فشل تعديل المتجر: ${response.statusMessage}");
    }
  }

  // حذف متجر (تغيير الحالة فقط)
  Future<void> deleteStore(int id) async {
    await apiService.patch('stores/delete/$id', {'state': 0});
  }
}
