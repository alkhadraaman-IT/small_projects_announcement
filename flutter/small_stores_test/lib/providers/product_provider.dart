import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/productmodel.dart';
import '../services/api_service.dart';
import '../services/favorit_api.dart';
import '../services/product_api.dart';
import '../services/store_api.dart';
import '../services/type_api.dart';
import '../core/constants/variables.dart' show a_connection_error, a_error_loading_data;

String productLoadErrorMessage(Object error) => switch (error) {
  DioException(
    type: DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout,
  ) =>
    a_connection_error,
  _ => a_error_loading_data,
};

typedef ProductInstance = ({int userId, int productId, Object instanceKey});

final productProvider = AsyncNotifierProvider.autoDispose
    .family<ProductNotifier, ProductState, ProductInstance>(
      ProductNotifier.new,
    );

class ProductState {
  const ProductState({
    this.product,
    this.typeName,
    this.storeName,
    this.storePhoto,
    this.likesCount = 0,
    this.productAvailable = false,
    this.error,
  });

  final ProductModel? product;
  final String? typeName;
  final String? storeName;
  final String? storePhoto;
  final int likesCount;
  final bool productAvailable;
  final String? error;

  ProductState withAvailability(ProductModel product, bool available) {
    return ProductState(
      product: product,
      typeName: typeName,
      storeName: storeName,
      storePhoto: storePhoto,
      likesCount: likesCount,
      productAvailable: available,
      error: error,
    );
  }
}

class ProductNotifier extends AsyncNotifier<ProductState> {
  ProductNotifier(ProductInstance instance) : _productId = instance.productId;

  final int _productId;
  final _api = ApiService();
  late final _products = ProductApi(apiService: _api);

  @override
  Future<ProductState> build() async {
    try {
      final product = await _products.getProduct(_productId);
      final type = await TypeApi(apiService: _api).getType(product.type_id);
      final store = await StoreApi(apiService: _api).getStore(product.store_id);
      final likes = await FavoritApi(
        apiService: _api,
      ).getProductLikesCount(product.id);
      return ProductState(
        product: product,
        typeName: type.type_name,
        storeName: store.store_name,
        storePhoto: store.store_photo,
        likesCount: likes,
        productAvailable: product.product_available == 1,
      );
    } catch (error) {
      final message =
          'خطأ أثناء جلب المنتج أو المتجر أو النوع او عدد معجبين: $error';
      AppLogger.log(message);
      return ProductState(error: productLoadErrorMessage(error));
    }
  }

  Future<bool> toggleAvailability(bool newValue) async {
    final requestRef = ref;
    final previous = state.asData?.value;
    final product = previous?.product;
    if (previous == null || product == null) return false;

    final availability = newValue ? 1 : 0;
    final updatedProduct = ProductModel.fromJson({
      ...product.toJson(),
      'product_available': availability,
    });
    state = AsyncData(previous.withAvailability(updatedProduct, newValue));

    try {
      await _products.updateProduct(
        product.id,
        product_available: availability,
      );
      return true;
    } catch (_) {
      if (requestRef.mounted &&
          identical(state.value?.product, updatedProduct)) {
        state = AsyncData(previous);
      }
      return false;
    }
  }

  Future<void> deleteProduct() =>
      _products.deleteProduct(state.value?.product?.id ?? _productId);

  void reload() => ref.invalidateSelf();
}
