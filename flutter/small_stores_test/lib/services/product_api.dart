import 'dart:convert';
import 'dart:io';
import 'dart:typed_data'; // إضافة هذا الاستيراد

import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../models/productmodel.dart';
import 'api_service.dart';

class ProductApi {
  final ApiService apiService;

  ProductApi({required this.apiService});
  // عرض مستخدم واحد
  Future<ProductModel> getProduct(int id) async {
    final data = await apiService.get('products/view/$id');
    return ProductModel.fromJson(data);
  }

  // عرض جميع المستخدمين
  Future<List<ProductModel>> getProducts(int id) async {
    final data = await apiService.get('products/view/stores/$id');
    return (data as List)
        .map((product) => ProductModel.fromJson(product))
        .toList();
  }

  /*// إضافة مستخدم جديد
  Future<Product> addProduct(Product product) async {
    final data = await apiService.post('products', product.toJson());
    return Product.fromJson(data);
  }*/
  /// إضافة منتج جديد (النسخة المعدلة)
  Future<ProductModel> addProduct({
    required int store_id,
    required String product_name,
    required int type_id,
    required String product_description,
    required String product_price,
    int product_available = 1,
    int product_state = 1,
    required Uint8List product_photo_1,
    Uint8List? product_photo_2,
    Uint8List? product_photo_3,
    Uint8List? product_photo_4,
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};

    fields['store_id'] = store_id.toString();
    fields['product_name'] = product_name;
    fields['type_id'] = type_id.toString();
    fields['product_description'] = product_description;
    fields['product_price'] = product_price;
    fields['product_available'] = product_available.toString();
    fields['product_state'] = product_state.toString();

    files['product_photo_1'] = MultipartFile.fromBytes(
      product_photo_1,
      filename: 'product_1.jpg',
    );

    final response = await apiService.request(
      'POST',
      'products/add',
      data: FormData.fromMap({...fields, ...files}),
    );

    if (response.statusCode == 201) {
      final jsonData = jsonDecode(response.data ?? '');
      return ProductModel.fromJson(jsonData['product']);
    } else {
      String errorMessage = "فشل الإضافة";

      try {
        final jsonData = jsonDecode(response.data ?? '');
        if (jsonData is Map && jsonData.containsKey('message')) {
          errorMessage = jsonData['message'];
        } else {
          errorMessage = "فشل الإضافة: ${response.statusMessage}";
        }
      } catch (_) {
        errorMessage = "فشل الإضافة: ${response.statusMessage}";
      }

      throw errorMessage; // 🔥 نرمي نص فقط، بدون Exception
    }
  }

  Future<ProductModel> updateProduct(
    int id, {
    int? store_id,
    String? product_name,
    int? type_id,
    String? product_description,
    String? product_price,
    int? product_available,
    int? product_state,

    // صورة 1 (اختيارية في التعديل)، إن وُجدت تُستبدل القديمة
    File? product_photo_file_1, // للموبايل
    Uint8List? product_photo_bytes_1, // للويب
    // باقي الصور (اختياري)
    File? product_photo_file_2,
    Uint8List? product_photo_bytes_2,
    File? product_photo_file_3,
    Uint8List? product_photo_bytes_3,
    File? product_photo_file_4,
    Uint8List? product_photo_bytes_4,
  }) async {
    final fields = <String, String>{};
    final files = <String, MultipartFile>{};

    // Laravel PATCH
    fields['_method'] = 'PATCH';

    // حقول عادية
    if (store_id != null) fields['store_id'] = store_id.toString();
    if (product_name != null) fields['product_name'] = product_name;
    if (type_id != null) fields['type_id'] = type_id.toString();
    if (product_description != null) {
      fields['product_description'] = product_description;
    }
    if (product_price != null) fields['product_price'] = product_price;
    if (product_available != null) {
      fields['product_available'] = product_available.toString();
    }
    if (product_state != null) {
      fields['product_state'] = product_state.toString();
    }

    // ✅ الصورة 1: إن وُجدت (File أو Bytes) نرفعها؛ غير هيك ما منبعث شي -> تبقى القديمة
    if (!kIsWeb && product_photo_file_1 != null) {
      files['product_photo_1'] = await MultipartFile.fromFile(
        product_photo_file_1.path,
      );
    } else if (kIsWeb && product_photo_bytes_1 != null) {
      files['product_photo_1'] = MultipartFile.fromBytes(
        product_photo_bytes_1,
        filename: 'product_1.jpg',
      );
    }

    // الصور 2-4 (اختياري)
    if (!kIsWeb && product_photo_file_2 != null) {
      files['product_photo_2'] = await MultipartFile.fromFile(
        product_photo_file_2.path,
      );
    } else if (kIsWeb && product_photo_bytes_2 != null) {
      files['product_photo_2'] = MultipartFile.fromBytes(
        product_photo_bytes_2,
        filename: 'product_2.jpg',
      );
    }

    if (!kIsWeb && product_photo_file_3 != null) {
      files['product_photo_3'] = await MultipartFile.fromFile(
        product_photo_file_3.path,
      );
    } else if (kIsWeb && product_photo_bytes_3 != null) {
      files['product_photo_3'] = MultipartFile.fromBytes(
        product_photo_bytes_3,
        filename: 'product_3.jpg',
      );
    }

    if (!kIsWeb && product_photo_file_4 != null) {
      files['product_photo_4'] = await MultipartFile.fromFile(
        product_photo_file_4.path,
      );
    } else if (kIsWeb && product_photo_bytes_4 != null) {
      files['product_photo_4'] = MultipartFile.fromBytes(
        product_photo_bytes_4,
        filename: 'product_4.jpg',
      );
    }

    final response = await apiService.request(
      'POST',
      'products/update/$id',
      data: FormData.fromMap({...fields, ...files}),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final jsonData = jsonDecode(response.data ?? '');
      return ProductModel.fromJson(jsonData['product']);
    } else {
      String errorMessage = "فشل التعديل";

      try {
        final jsonData = jsonDecode(response.data ?? '');
        if (jsonData is Map && jsonData.containsKey('message')) {
          errorMessage = jsonData['message']; // ✅ ناخذ الرسالة من السيرفر
        } else {
          errorMessage = "فشل التعديل: ${response.statusMessage}";
        }
      } catch (_) {
        errorMessage = "فشل التعديل: ${response.statusMessage}";
      }

      throw errorMessage; // 🔥 نرمي النص نفسه
    }
  }

  // حذف مستخدم (تعديل الحقل state)
  Future<void> deleteProduct(int id) async {
    await apiService.patch('products/delete/$id', {'state': 0});
  }
}
