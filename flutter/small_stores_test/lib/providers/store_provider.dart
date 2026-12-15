import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/storemodel.dart';
import '../services/api_service.dart';
import '../services/class_api.dart';
import '../services/store_api.dart';
import '../core/constants/variables.dart' show a_connection_error, a_error_loading_data;

typedef StoreInstance = ({int? userId, int storeId, Object instanceKey});

final storeProvider = AsyncNotifierProvider.autoDispose
    .family<StoreNotifier, StoreState, StoreInstance>(StoreNotifier.new);

class StoreState {
  const StoreState({this.store, this.className, this.error});

  final StoreModel? store;
  final String? className;
  final String? error;
}

class StoreNotifier extends AsyncNotifier<StoreState> {
  StoreNotifier(StoreInstance instance) : _storeId = instance.storeId;

  final int _storeId;
  final _api = ApiService();
  late final _stores = StoreApi(apiService: _api);

  @override
  Future<StoreState> build() async {
    try {
      final stores = await _stores.getStores();
      final classes = await ClassApi(apiService: _api).getClasses();
      final store = stores.firstWhere((store) => store.id == _storeId);
      final category = classes.firstWhere(
        (category) => category.id == store.class_id,
      );
      return StoreState(store: store, className: category.class_name);
    } catch (error) {
      AppLogger.log('Error loading store: $error');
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
      return StoreState(error: message);
    }
  }

  Future<void> deleteStore() => _stores.deleteStore(_storeId);
}
