import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/classmodel.dart';
import '../models/storemodel.dart';
import '../services/api_service.dart';
import '../services/class_api.dart';
import '../services/store_api.dart';
import '../core/constants/variables.dart' show a_connection_error, a_error_loading_data;

final homeProvider = AsyncNotifierProvider.autoDispose<HomeNotifier, HomeState>(
  HomeNotifier.new,
);

class HomeState {
  const HomeState._({
    this.allStores = const [],
    this.filteredStores = const [],
    this.categories = const [],
    this.searchQuery = '',
    this.selectedCategoryId,
    this.error,
  });

  final List<StoreModel> allStores;
  final List<StoreModel> filteredStores;
  final List<ClassModel> categories;
  final String searchQuery;
  final int? selectedCategoryId;
  final String? error;

  HomeState copyWith({
    List<StoreModel>? allStores,
    List<StoreModel>? filteredStores,
    List<ClassModel>? categories,
    String? searchQuery,
    int? Function()? selectedCategoryId,
    String? error,
  }) {
    return HomeState._(
      allStores:
          allStores == null ? this.allStores : List.unmodifiable(allStores),
      filteredStores:
          filteredStores == null
              ? this.filteredStores
              : List.unmodifiable(filteredStores),
      categories:
          categories == null ? this.categories : List.unmodifiable(categories),
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId:
          selectedCategoryId == null
              ? this.selectedCategoryId
              : selectedCategoryId(),
      error: error ?? this.error,
    );
  }
}

class HomeNotifier extends AsyncNotifier<HomeState> {
  // Search can run after stores arrive but before categories finish.
  HomeState _duringLoad = const HomeState._();

  @override
  Future<HomeState> build() async {
    _duringLoad = const HomeState._();
    final apiService = ApiService();
    final stores = AsyncValue.guard(
      () => StoreApi(apiService: apiService).getStores(),
    );
    final categories = AsyncValue.guard(
      () => ClassApi(apiService: apiService).getClasses(),
    );

    final storeResult = await stores;
    if (storeResult case AsyncError(:final error)) return _loadFailed(error);
    final allStores = storeResult.requireValue;
    _duringLoad = _duringLoad.copyWith(allStores: allStores);

    final categoryResult = await categories;
    if (categoryResult case AsyncError(:final error)) return _loadFailed(error);
    return _duringLoad.copyWith(
      categories: categoryResult.requireValue,
      filteredStores: allStores,
    );
  }

  HomeState _loadFailed(Object error) {
    AppLogger.log('$a_error_loading_data: $error');
    final message = switch (error) {
      DioException(
        type: DioExceptionType.connectionError ||
            DioExceptionType.connectionTimeout ||
            DioExceptionType.sendTimeout ||
            DioExceptionType.receiveTimeout,
      ) =>
        a_connection_error,
      _ => a_error_loading_data,
    };
    return _duringLoad.copyWith(error: message);
  }

  void setSearchQuery(String query) {
    final current = state.asData?.value ?? _duringLoad;
    if (query == current.searchQuery) return;
    _filter(current.copyWith(searchQuery: query));
  }

  void selectCategory(int? categoryId) {
    final current = state.asData?.value ?? _duringLoad;
    _filter(current.copyWith(selectedCategoryId: () => categoryId));
  }

  void _filter(HomeState current) {
    final query = current.searchQuery.toLowerCase();
    final categoryId = current.selectedCategoryId;
    final filtered =
        current.allStores.where((store) {
          final matchesSearch = store.store_name.toLowerCase().contains(query);
          final matchesCategory =
              categoryId == null || store.class_id == categoryId;
          return matchesSearch && matchesCategory;
        }).toList();
    final next = current.copyWith(filteredStores: filtered);
    if (state.isLoading) {
      _duringLoad = next;
    } else {
      state = AsyncData(next);
    }
  }
}
