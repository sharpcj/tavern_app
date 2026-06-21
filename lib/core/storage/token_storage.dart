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
  // 当前用户快照（CurrentUser JSON）。含 email 等 PII，必须与 token 一样存安全存储，
  // 用途：离线/弱网启动时恢复登录态与账号状态，避免无网络被强制踢回登录页。
  static const _userKey = 'tavern_current_user';

  Future<String?> readAccess() => _storage.read(key: _accessKey);
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);

  /// 读取缓存的当前用户 JSON 字符串（无则返回 null）。
  Future<String?> readUser() => _storage.read(key: _userKey);

  /// 缓存当前用户 JSON 字符串（登录 / me() 成功后调用）。
  Future<void> saveUser(String userJson) => _storage.write(key: _userKey, value: userJson);

  /// 清除缓存的当前用户（登出 / 认证失效时调用）。
  Future<void> clearUser() => _storage.delete(key: _userKey);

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
    await _storage.delete(key: _userKey);
  }

  Future<bool> get hasAccess async => (await readAccess())?.isNotEmpty ?? false;
}
