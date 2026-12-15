import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/app_logger.dart';

class StorageService {
  static const _tokenKey = 'access_token';
  static const _roleKey = 'user_role';

  final _secureStorage = const FlutterSecureStorage();
  late final _prefs = SharedPreferences.getInstance();
  Future<void>? _migration;

  Future<void> migrateFromSharedPrefs() => _migration ??= _migrateToken();

  Future<void> _migrateToken() async {
    try {
      final prefs = await _prefs;
      final legacyToken = prefs.getString(_tokenKey);
      final secureToken = await _secureStorage.read(key: _tokenKey);
      if (secureToken == null || secureToken.isEmpty) {
        if (legacyToken == null || legacyToken.isEmpty) return;
        await _secureStorage.write(key: _tokenKey, value: legacyToken);
      }

      final legacyType = prefs.getInt('userType');
      if (legacyType != null) {
        final existingRole = await _secureStorage.read(key: _roleKey);
        if (existingRole == null || existingRole.isEmpty) {
          await _secureStorage.write(
            key: _roleKey,
            value: _roleFromType(legacyType),
          );
        }
      }

      if (legacyToken != null && legacyToken.isNotEmpty) {
        await _deleteLegacyToken();
      }
    } catch (_) {
      AppLogger.log('StorageService.migrateFromSharedPrefs: تعذّر إكمال النقل');
    }
  }

  String _roleFromType(int type) => switch (type) {
    0 => 'admin',
    1 => 'store_owner',
    2 => 'viewer',
    _ => 'user',
  };

  Future<String?> readToken() async {
    await migrateFromSharedPrefs();
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) return token;
    } catch (_) {
      AppLogger.log(
        'StorageService.readToken: تعذّرت القراءة من التخزين الآمن',
      );
    }
    return (await _prefs).getString(_tokenKey);
  }

  Future<void> writeToken(String token) async {
    await migrateFromSharedPrefs();
    await _secureStorage.write(key: _tokenKey, value: token);
    try {
      await _deleteLegacyToken();
    } catch (_) {
      AppLogger.log('StorageService.writeToken: تعذّر حذف النسخة القديمة');
    }
  }

  Future<void> deleteToken() async {
    await migrateFromSharedPrefs();
    await _deleteLegacyToken();
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _roleKey);
  }

  Future<String?> readRole() async {
    try {
      return await _secureStorage.read(key: _roleKey);
    } catch (_) {
      AppLogger.log('StorageService.readRole: تعذّرت قراءة الدور');
      return null;
    }
  }

  Future<void> writeRole(String role) =>
      _secureStorage.write(key: _roleKey, value: role);

  Future<void> _deleteLegacyToken() async {
    final prefs = await _prefs;
    if (prefs.containsKey(_tokenKey) && !await prefs.remove(_tokenKey)) {
      await prefs.reload();
      if (prefs.containsKey(_tokenKey)) {
        throw StateError('تعذّر حذف رمز الجلسة القديم');
      }
    }
  }
}
