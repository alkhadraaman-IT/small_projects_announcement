import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/storemodel.dart';
import '../services/api_service.dart';
import '../core/constants/variables.dart' show a_connection_error, a_error_loading_data;

typedef MyStoreInstance = ({int userId, Object instanceKey});

final myStoreProvider = AsyncNotifierProvider.autoDispose
    .family<MyStoreNotifier, MyStoreState, MyStoreInstance>(
      MyStoreNotifier.new,
    );

class MyStoreState {
  const MyStoreState._({
    this.stores = const [],
    this.filteredStores = const [],
    this.error,
  });

  final List<StoreModel> stores;
  final List<StoreModel> filteredStores;
  final String? error;
}

class MyStoreNotifier extends AsyncNotifier<MyStoreState> {
  MyStoreNotifier(MyStoreInstance instance) : _userId = instance.userId;

  final int _userId;

  @override
  Future<MyStoreState> build() async {
    try {
      final stores = List<StoreModel>.unmodifiable(
        await loadUserStores(ApiService(), _userId),
      );
      return MyStoreState._(stores: stores, filteredStores: stores);
    } catch (error) {
      AppLogger.log('Error loading my stores: $error');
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
      return MyStoreState._(error: message);
    }
  }

  void filterStores(String query) {
    final current = state.asData?.value;
    if (current == null) return;
    final search = query.toLowerCase();
    final filtered = current.stores.where(
      (store) =>
          store.store_name.toLowerCase().contains(search) ||
          store.store_place.toLowerCase().contains(search),
    );
    state = AsyncData(
      MyStoreState._(
        stores: current.stores,
        filteredStores: List.unmodifiable(filtered),
        error: current.error,
      ),
    );
  }
}

// Keep the transport error from the shared client so callers can distinguish
// a connection failure from a bad response.
Future<List<StoreModel>> loadUserStores(ApiService api, int userId) async {
  final response = await api.get('stores/view/user/$userId');
  if (response is! Map<String, dynamic> || response['success'] != true) {
    throw const FormatException('Could not load user stores');
  }
  return switch (response['data']) {
    final List<dynamic> data =>
      data
          .map((item) => StoreModel.fromJson(item as Map<String, dynamic>))
          .toList(),
    final Map<String, dynamic> data => [StoreModel.fromJson(data)],
    _ => throw const FormatException('Expected user store data'),
  };
}
