import 'package:shared_preferences/shared_preferences.dart';

/// 轻量非敏感配置存储（实时 cursor、轮询配置等）。
///
/// 绝不在此存储 token / 密码 / 完整联系方式等敏感信息。
class PrefsStorage {
  PrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _realtimeCursorKey = 'tavern_realtime_last_event_id';

  static Future<PrefsStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PrefsStorage(prefs);
  }

  /// 实时事件 cursor（last_event_id），只增不减。
  int get realtimeCursor => _prefs.getInt(_realtimeCursorKey) ?? 0;

  Future<void> setRealtimeCursor(int value) async {
    final current = realtimeCursor;
    if (value > current) {
      await _prefs.setInt(_realtimeCursorKey, value);
    }
  }

  Future<void> clearRealtimeCursor() => _prefs.remove(_realtimeCursorKey);
}
