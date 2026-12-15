import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/favoritemodel.dart';
import '../models/productmodel.dart';
import '../services/api_service.dart';
import '../services/favorit_api.dart';
import '../services/product_api.dart';
import 'product_provider.dart';

final productFavoriteProvider = AsyncNotifierProvider.autoDispose
    .family<ProductFavoriteNotifier, ProductFavoriteState, ProductInstance>(
      ProductFavoriteNotifier.new,
    );

enum FavoriteToggleResult { added, removed, duplicate, failure }

class ProductFavoriteState {
  const ProductFavoriteState({
    this.product,
    this.existingFavorite,
    this.likesCount = 0,
    this.error,
    this.loadError,
    this.isToggling = false,
  });

  final ProductModel? product;
  final Favorit? existingFavorite;
  final int likesCount;
  final String? error;
  final String? loadError;
  final bool isToggling;

  ProductFavoriteState copyWith({
    Favorit? existingFavorite,
    int? likesCount,
    String? error,
    String? loadError,
    bool? isToggling,
  }) {
    return ProductFavoriteState(
      product: product,
      existingFavorite: existingFavorite ?? this.existingFavorite,
      likesCount: likesCount ?? this.likesCount,
      error: error ?? this.error,
      loadError: loadError ?? this.loadError,
      isToggling: isToggling ?? this.isToggling,
    );
  }
}

class ProductFavoriteNotifier extends AsyncNotifier<ProductFavoriteState> {
  ProductFavoriteNotifier(this._instance);

  final ProductInstance _instance;
  final _api = ApiService();
  late final _favorites = FavoritApi(apiService: _api);
  ProductFavoriteState? _beforeReload;
  int _pendingToggles = 0;

  @override
  Future<ProductFavoriteState> build() {
    final previous = _beforeReload;
    _beforeReload = null;
    final details = _loadProductAndFavorite(
      previous ?? const ProductFavoriteState(),
    );
    // The initial count request must not hold up the product or heart.
    if (previous == null) unawaited(refreshCount());
    return details;
  }

  Future<ProductFavoriteState> _loadProductAndFavorite(
    ProductFavoriteState previous,
  ) async {
    try {
      final product = await ProductApi(
        apiService: _api,
      ).getProduct(_instance.productId);
      Favorit? existingFavorite;
      String? error;
      try {
        final favorites = await _favorites.getFavoritsAll(_instance.userId);
        for (final favorite in favorites) {
          if (favorite.product_id == _instance.productId) {
            existingFavorite = favorite;
            break;
          }
        }
      } catch (exception) {
        error = 'Warning: Could not load favorites: $exception';
        AppLogger.log(error);
      }
      return ProductFavoriteState(
        product: product,
        existingFavorite: existingFavorite,
        likesCount: previous.likesCount,
        error: error,
        isToggling: _pendingToggles > 0,
      );
    } catch (error) {
      AppLogger.log('Error loading data: $error');
      return previous.copyWith(
        error: error.toString(),
        loadError: productLoadErrorMessage(error),
        isToggling: _pendingToggles > 0,
      );
    }
  }

  Future<FavoriteToggleResult> toggleFavorite() async {
    final requestRef = ref;
    await future;
    if (!requestRef.mounted) return FavoriteToggleResult.failure;
    final current = state.requireValue;
    final existing = current.existingFavorite;
    _pendingToggles++;
    state = AsyncData(current.copyWith(isToggling: true));

    try {
      final Favorit next;
      if (existing == null) {
        next = await _favorites.addFavorit(
          user_id: _instance.userId,
          product_id: _instance.productId,
        );
      } else {
        next = Favorit(
          id: existing.id,
          user_id: _instance.userId,
          product_id: _instance.productId,
          state: existing.state == 1 ? 0 : 1,
        );
        await _favorites.updateFavorit(existing.id, next);
      }

      if (requestRef.mounted) {
        state = AsyncData(state.requireValue.copyWith(existingFavorite: next));
        await refreshCount();
      }
      return existing != null && next.state == 0
          ? FavoriteToggleResult.removed
          : FavoriteToggleResult.added;
    } catch (error) {
      final message = error.toString();
      if (existing == null &&
          (message.contains('409') || message.contains('مضاف مسبقاً'))) {
        return FavoriteToggleResult.duplicate;
      }
      AppLogger.log('Error in favorite toggle: $error');
      if (requestRef.mounted) {
        state = AsyncData(state.requireValue.copyWith(error: message));
      }
      return FavoriteToggleResult.failure;
    } finally {
      _pendingToggles--;
      if (requestRef.mounted) {
        state = AsyncData(
          state.requireValue.copyWith(isToggling: _pendingToggles > 0),
        );
      }
    }
  }

  Future<void> reload() async {
    _beforeReload = state.value;
    ref.invalidateSelf();
    await future;
  }

  Future<void> refreshCount() async {
    final requestRef = ref;
    try {
      final count = await _favorites.getProductLikesCount(_instance.productId);
      if (!requestRef.mounted) return;
      await future;
      if (!requestRef.mounted) return;
      state = AsyncData(state.requireValue.copyWith(likesCount: count));
    } catch (error) {
      if (requestRef.mounted) {
        AppLogger.log('Error updating likes count: $error');
      }
    }
  }
}
