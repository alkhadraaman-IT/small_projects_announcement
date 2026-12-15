import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/announcementmodel.dart';
import '../models/storemodel.dart';
import '../services/announcement_api.dart';
import '../services/api_service.dart';
import '../services/store_api.dart';
import '../core/constants/variables.dart'
    show a_connection_error, a_announcements_loading_error;

typedef AnnouncementInstance = ({int userId, Object instanceKey});

final announcementProvider = AsyncNotifierProvider.autoDispose
    .family<AnnouncementNotifier, AnnouncementState, AnnouncementInstance>(
      AnnouncementNotifier.new,
    );

class AnnouncementState {
  const AnnouncementState._({
    this.announcements = const [],
    this.filteredAnnouncements = const [],
    this.stores = const {},
    this.error,
  });

  final List<Announcement> announcements;
  final List<Announcement> filteredAnnouncements;
  final Map<int, StoreModel> stores;
  final String? error;

  AnnouncementState withLists({
    Iterable<Announcement>? announcements,
    required Iterable<Announcement> filteredAnnouncements,
  }) {
    return AnnouncementState._(
      announcements:
          announcements == null
              ? this.announcements
              : List.unmodifiable(announcements),
      filteredAnnouncements: List.unmodifiable(filteredAnnouncements),
      stores: stores,
      error: error,
    );
  }
}

class AnnouncementNotifier extends AsyncNotifier<AnnouncementState> {
  AnnouncementNotifier(AnnouncementInstance _) : _userId = null;
  AnnouncementNotifier.forUser(AnnouncementInstance instance)
    : _userId = instance.userId;

  final int? _userId;
  final _api = ApiService();

  @override
  Future<AnnouncementState> build() async {
    try {
      final api = AnnouncementApi(apiService: _api);
      final userId = _userId;
      final fetched =
          userId == null
              ? await api.getAnnouncements()
              : await api.getMyAnnouncements(userId);
      final storeApi = StoreApi(apiService: _api);
      final stores = <int, StoreModel>{};
      for (final announcement in fetched) {
        final storeId = announcement.store_id;
        if (!stores.containsKey(storeId)) {
          stores[storeId] = await storeApi.getStore(storeId);
        }
      }
      final announcements = List<Announcement>.unmodifiable(fetched.reversed);
      return AnnouncementState._(
        announcements: announcements,
        filteredAnnouncements: announcements,
        stores: Map.unmodifiable(stores),
      );
    } catch (error) {
      AppLogger.log('$a_announcements_loading_error: $error');
      final message = switch (error) {
        DioException(
          type: DioExceptionType.connectionError ||
              DioExceptionType.connectionTimeout ||
              DioExceptionType.sendTimeout ||
              DioExceptionType.receiveTimeout,
        ) =>
          a_connection_error,
        _ => a_announcements_loading_error,
      };
      return AnnouncementState._(error: message);
    }
  }

  void applyFilters(String query, {DateTime? start, DateTime? end}) {
    final current = state.asData?.value;
    if (current == null) return;

    final search = query.toLowerCase();
    final filtered = current.announcements.where((announcement) {
      final storeName = current.stores[announcement.store_id]?.store_name ?? '';
      final description = announcement.announcement_description;
      if (!storeName.toLowerCase().contains(search) &&
          !description.toLowerCase().contains(search)) {
        return false;
      }
      if (start == null || end == null) return true;
      final date = DateTime.tryParse(announcement.announcement_date);
      return date != null && !date.isBefore(start) && !date.isAfter(end);
    });
    state = AsyncData(current.withLists(filteredAnnouncements: filtered));
  }
}
