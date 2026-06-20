import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Token 安全存储封装。
///
/// access / refresh token 必须存安全存储，不可放明文 prefs，不可写日志。
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  final FlutterSecureStorage _storage;

  static const _accessKey = 'tavern_access_token';
  static const _refreshKey = 'tavern_refresh_token';

  Future<String?> readAccess() => _storage.read(key: _accessKey);
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);

  /// 保存 token 对。注意后端 ROTATE_REFRESH_TOKENS=True，刷新返回的新 refresh 必须覆盖旧值。
  Future<void> saveTokens({required String access, required String refresh}) async {
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  /// 仅更新 access（部分刷新场景）。
  Future<void> saveAccess(String access) => _storage.write(key: _accessKey, value: access);

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  Future<bool> get hasAccess async => (await readAccess())?.isNotEmpty ?? false;
}
