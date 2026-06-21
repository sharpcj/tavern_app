import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// 轻量非敏感持久化层（SharedPreferences 封装）。
///
/// 统一承载三类「运行期可变、跨启动保留、非敏感」的轻量值，按 key 前缀分命名空间：
/// - 系统/内部状态：`tavern_realtime_*`（实时 cursor 等，全局）。
/// - 应用配置/偏好：`tavern_cfg_*`（主题、开关等，全局，不分用户）。
/// - 缓存 KV：`tavern_kv_<accountId>_*`（未读数、同步时间戳等，按用户隔离）。
///
/// 绝不在此存储 token / 密码 / 完整联系方式等敏感信息——
/// 凭证走 flutter_secure_storage，PII 走 Drift 加密列。
class PrefsStorage {
  PrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  // ── 命名空间前缀 ───────────────────────────────────────────
  static const _realtimeCursorKey = 'tavern_realtime_last_event_id';
  static const _cfgPrefix = 'tavern_cfg_';
  static const _kvPrefix = 'tavern_kv_';

  // 配置项 key（全局）。
  static const _cfgThemeMode = '${_cfgPrefix}theme_mode';

  static Future<PrefsStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PrefsStorage(prefs);
  }

  // ── 系统/内部状态 ─────────────────────────────────────────

  /// 实时事件 cursor（last_event_id），只增不减。
  int get realtimeCursor => _prefs.getInt(_realtimeCursorKey) ?? 0;

  Future<void> setRealtimeCursor(int value) async {
    final current = realtimeCursor;
    if (value > current) {
      await _prefs.setInt(_realtimeCursorKey, value);
    }
  }

  Future<void> clearRealtimeCursor() => _prefs.remove(_realtimeCursorKey);

  // ── 应用配置 / 偏好（全局，不分用户）─────────────────────────

  /// 主题模式偏好，默认跟随系统。示例配置项，演示 cfg 命名空间用法。
  ThemeMode get themeMode {
    switch (_prefs.getString(_cfgThemeMode)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    return _prefs.setString(_cfgThemeMode, value);
  }

  /// 通用配置读写（供其它非敏感偏好复用，自动拼 cfg 前缀）。
  String? cfgGetString(String key) => _prefs.getString('$_cfgPrefix$key');
  Future<void> cfgSetString(String key, String value) =>
      _prefs.setString('$_cfgPrefix$key', value);
  bool? cfgGetBool(String key) => _prefs.getBool('$_cfgPrefix$key');
  Future<void> cfgSetBool(String key, bool value) =>
      _prefs.setBool('$_cfgPrefix$key', value);
  Future<void> cfgRemove(String key) => _prefs.remove('$_cfgPrefix$key');

  // ── 缓存 KV（按用户隔离）──────────────────────────────────

  String _kvKey(String accountId, String key) =>
      '$_kvPrefix${accountId}_$key';

  /// 读取某用户的 KV 字符串值。
  String? kvGetString(String accountId, String key) =>
      _prefs.getString(_kvKey(accountId, key));

  Future<void> kvSetString(String accountId, String key, String value) =>
      _prefs.setString(_kvKey(accountId, key), value);

  /// 读取某用户的 KV 整数值（如未读数）。
  int? kvGetInt(String accountId, String key) =>
      _prefs.getInt(_kvKey(accountId, key));

  Future<void> kvSetInt(String accountId, String key, int value) =>
      _prefs.setInt(_kvKey(accountId, key), value);

  Future<void> kvRemove(String accountId, String key) =>
      _prefs.remove(_kvKey(accountId, key));

  /// 清空某用户的全部 KV（登出时调用），不影响 cfg / realtime 命名空间。
  Future<void> clearUserKv(String accountId) async {
    final prefix = '$_kvPrefix${accountId}_';
    final keys = _prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }
}
