import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/favoritemodel.dart';
import '../models/productmodel.dart';
import '../models/storemodel.dart';
import '../services/api_service.dart';
import '../services/favorit_api.dart';
import '../services/product_api.dart';
import '../services/store_api.dart';

typedef FavoritesRoute = ({int userId, Object routeKey});

final favoritesProvider = AsyncNotifierProvider.autoDispose
    .family<FavoritesNotifier, FavoritesState, FavoritesRoute>(
      FavoritesNotifier.new,
    );

class FavoriteItem {
  const FavoriteItem({
    required this.product,
    required this.favorite,
    required this.store,
  });

  final ProductModel product;
  final Favorit favorite;
  final StoreModel store;
}

class FavoritesState {
  const FavoritesState._({
    this.items = const [],
    this.filteredItems = const [],
    this.error,
  });

  final List<FavoriteItem> items;
  final List<FavoriteItem> filteredItems;
  final String? error;

  FavoritesState copyWith({
    List<FavoriteItem>? items,
    List<FavoriteItem>? filteredItems,
    String? error,
  }) {
    return FavoritesState._(
      items: items == null ? this.items : List.unmodifiable(items),
      filteredItems:
          filteredItems == null
              ? this.filteredItems
              : List.unmodifiable(filteredItems),
      error: error ?? this.error,
    );
  }
}

class FavoritesNotifier extends AsyncNotifier<FavoritesState> {
  FavoritesNotifier(FavoritesRoute route) : _userId = route.userId;

  final int _userId;

  @override
  Future<FavoritesState> build() async {
    try {
      final apiService = ApiService();
      final favoritApi = FavoritApi(apiService: apiService);
      final productApi = ProductApi(apiService: apiService);
      final storeApi = StoreApi(apiService: apiService);
      final favorites = await favoritApi.getFavorits(_userId);

      final items = <FavoriteItem>[];
      for (final favorite in favorites) {
        final product = await productApi.getProduct(favorite.product_id);
        final store = await storeApi.getStore(product.store_id);
        items.add(
          FavoriteItem(product: product, favorite: favorite, store: store),
        );
      }

      final loadedItems = List<FavoriteItem>.unmodifiable(items);
      return FavoritesState._(items: loadedItems, filteredItems: loadedItems);
    } catch (error) {
      final message = 'خطأ في جلب المفضلات: $error';
      AppLogger.log(message);
      return FavoritesState._(error: message);
    }
  }

  void applyFilter(String query) {
    final current = state.asData?.value;
    if (current == null) return;

    final search = query.toLowerCase();
    final filtered =
        current.items
            .where(
              (item) =>
                  item.product.product_name.toLowerCase().contains(search),
            )
            .toList();
    state = AsyncData(current.copyWith(filteredItems: filtered));
  }
}
