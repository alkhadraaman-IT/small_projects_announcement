import 'dart:convert';
import 'api_service.dart' as network;
import '../models/productmodel.dart';

class ApiService {
  static const String baseUrl = network.ApiService.baseUrl;

  static Future<List<ProductModel>> fetchProducts() async {
    final response = await network.ApiService().request('GET', 'products');

    if (response.statusCode == 200) {
      List<dynamic> body = json.decode(response.data ?? '');
      List<ProductModel> products =
          body.map((item) => ProductModel.fromJson(item)).toList();
      return products;
    } else {
      throw Exception('فشل بجلب البيانات');
    }
  }
}
