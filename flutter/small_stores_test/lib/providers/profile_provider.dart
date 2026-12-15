import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../models/usermodel.dart';
import '../services/api_service.dart';
import '../services/user_api.dart';

typedef ProfileInstance = ({int userId, Object instanceKey});

final profileProvider = AsyncNotifierProvider.autoDispose
    .family<ProfileNotifier, ProfileState, ProfileInstance>(
      ProfileNotifier.new,
    );

class ProfileState {
  const ProfileState({this.user, this.error});

  final User? user;
  final String? error;

  ProfileState copyWith({User? user, String? error}) {
    return ProfileState(user: user ?? this.user, error: error ?? this.error);
  }
}

class ProfileNotifier extends AsyncNotifier<ProfileState> {
  ProfileNotifier(ProfileInstance instance) : _userId = instance.userId;

  final int _userId;
  final _api = UserApi(apiService: ApiService());

  @override
  Future<ProfileState> build() async {
    try {
      final user = await _api.getUser(_userId);
      return ProfileState(user: user);
    } catch (error) {
      final message = 'خطأ في جلب بيانات المستخدم: $error';
      AppLogger.log(message);
      return ProfileState(error: message);
    }
  }

  // Only call from ShowProfile — Profile never exposes delete UI.
  Future<void> deleteUser(int userId) => _api.deleteUser(userId);
}
