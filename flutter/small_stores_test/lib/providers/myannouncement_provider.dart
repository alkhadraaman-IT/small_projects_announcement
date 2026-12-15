import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/announcement_api.dart';
import '../services/api_service.dart';
import 'announcement_provider.dart';

final myAnnouncementProvider = AsyncNotifierProvider.autoDispose
    .family<MyAnnouncementNotifier, AnnouncementState, AnnouncementInstance>(
      MyAnnouncementNotifier.new,
    );

class MyAnnouncementNotifier extends AnnouncementNotifier {
  MyAnnouncementNotifier(super.instance) : super.forUser();

  final _announcements = AnnouncementApi(apiService: ApiService());

  Future<void> deleteAnnouncement(int id) async {
    final requestRef = ref;
    await _announcements.deleteAnnouncement(id);
    if (!requestRef.mounted) return;

    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(
      current.withLists(
        announcements: current.announcements.where((item) => item.id != id),
        filteredAnnouncements: current.filteredAnnouncements.where(
          (item) => item.id != id,
        ),
      ),
    );
  }
}
