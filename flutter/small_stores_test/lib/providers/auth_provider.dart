import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/app_logger.dart';
import '../services/storage_service.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthState {
  const AuthState({this.token, this.role, this.isLoading = false});

  final String? token;
  final String? role;
  final bool isLoading;
}

class AuthNotifier extends AsyncNotifier<AuthState> {
  final _storage = StorageService();
  late Future<void> _pending;

  @override
  Future<AuthState> build() {
    final restoration = _restore();
    _pending = restoration.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return restoration;
  }

  Future<AuthState> _restore() async {
    AppLogger.log('AuthNotifier.build');
    await _storage.migrateFromSharedPrefs();
    final token = await _storage.readToken();
    if (token == null || token.isEmpty) return const AuthState();
    return AuthState(token: token, role: await _storage.readRole());
  }

  Future<void> login({required String token, required String role}) {
    AppLogger.log('AuthNotifier.login');
    return _update(() async {
      await _storage.writeToken(token);
      await _storage.writeRole(role);
      if (ref.mounted) state = AsyncData(AuthState(token: token, role: role));
    });
  }

  Future<void> logout() {
    AppLogger.log('AuthNotifier.logout');
    return _update(() async {
      if (ref.mounted) state = const AsyncData(AuthState());
      await _storage.deleteToken();
    });
  }

  Future<void> _update(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.onError((Object _, StackTrace _) {});
    return next;
  }
}
