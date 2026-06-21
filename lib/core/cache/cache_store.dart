import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import 'app_database.dart';
import 'crypto/cache_cipher.dart';
import '../storage/prefs_storage.dart';

/// 读出的缓存实体（已合并明文 + 解密后的敏感字段）。
class CachedEntity {
  CachedEntity({required this.json, required this.updatedAt});

  /// 还原后的完整 JSON（明文字段 + 解密合并的敏感字段），可直接 fromJson。
  final Map<String, dynamic> json;

  /// 写入时间戳（ms）。
  final int updatedAt;
}

/// 缓存高层封装。
///
/// 职责：
/// - 结构化实体读写（Drift），含 PII 字段的 AES-GCM 加解密。
/// - 用户隔离：所有读写带 ownerAccountId。
/// - LRU：写入时按 entityType 裁剪超量旧行。
/// - 登出清理：clearUser 同时清 Drift 实体行 + 该用户的 SharedPreferences KV。
///
/// 注意：本类只负责「存取」，不做权限判断；缓存内容是后端按当时权限返回的快照。
class CacheStore {
  CacheStore({
    required AppDatabase database,
    required CacheCipher cipher,
    required PrefsStorage prefs,
  })  : _db = database,
        _cipher = cipher,
        _prefs = prefs;

  final AppDatabase _db;
  final CacheCipher _cipher;
  final PrefsStorage _prefs;

  /// 每类实体的 LRU 保留上限（列表类按 cacheKey 覆盖，天然不膨胀；详情类需裁剪）。
  static const int _defaultKeep = 200;

  // ── 结构化实体读写 ─────────────────────────────────────────

  /// 读取一条缓存实体。未命中或解密失败均返回 null（按无缓存处理）。
  ///
  /// [sensitiveKeys] 指定哪些字段属于 PII（存于加密列），读出后解密合并回 json。
  Future<CachedEntity?> readEntity({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
  }) async {
    final row = await _db.readEntry(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      cacheKey: cacheKey,
    );
    if (row == null) return null;

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(row.payload) as Map<String, dynamic>;
    } catch (_) {
      return null; // payload 损坏，按无缓存处理
    }

    if (row.payloadEnc.isNotEmpty) {
      try {
        final decrypted = await _cipher.decryptString(row.payloadEnc);
        final sensitive = jsonDecode(decrypted) as Map<String, dynamic>;
        json.addAll(sensitive); // 敏感字段合并回完整 json
      } on CacheDecryptException {
        return null; // 解密失败，按无缓存处理，调用方走网络重建
      } catch (_) {
        return null;
      }
    }

    return CachedEntity(json: json, updatedAt: row.updatedAt);
  }

  /// 写入 / 覆盖一条缓存实体。
  ///
  /// [json] 为完整实体 JSON；[sensitiveKeys] 中的字段会被剥离、加密后单独存
  /// payload_enc，其余字段明文存 payload。非 PII 实体传空 [sensitiveKeys] 即可。
  Future<void> writeEntity({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
    required Map<String, dynamic> json,
    String? entityId,
    Set<String> sensitiveKeys = const {},
    int keep = _defaultKeep,
  }) async {
    final plain = Map<String, dynamic>.from(json);
    var payloadEnc = '';

    if (sensitiveKeys.isNotEmpty) {
      final sensitive = <String, dynamic>{};
      for (final k in sensitiveKeys) {
        if (plain.containsKey(k)) {
          sensitive[k] = plain.remove(k);
        }
      }
      if (sensitive.isNotEmpty) {
        payloadEnc = await _cipher.encryptString(jsonEncode(sensitive));
      }
    }

    await _db.upsertEntry(
      CacheEntriesCompanion.insert(
        ownerAccountId: ownerAccountId,
        entityType: entityType,
        cacheKey: cacheKey,
        entityId: Value(entityId),
        payload: jsonEncode(plain),
        payloadEnc: Value(payloadEnc),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    // LRU 裁剪（列表类通常单 key 覆盖，keep 大也无妨；详情类生效）。
    await _db.trimEntityType(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      keep: keep,
    );
  }

  // ── KV（委托 PrefsStorage，按用户隔离）────────────────────────

  int? kvGetInt(String accountId, String key) =>
      _prefs.kvGetInt(accountId, key);

  Future<void> kvSetInt(String accountId, String key, int value) =>
      _prefs.kvSetInt(accountId, key, value);

  String? kvGetString(String accountId, String key) =>
      _prefs.kvGetString(accountId, key);

  Future<void> kvSetString(String accountId, String key, String value) =>
      _prefs.kvSetString(accountId, key, value);

  // ── 登出清理 ──────────────────────────────────────────────

  /// 清空某用户的全部缓存：Drift 实体行 + SharedPreferences KV。
  /// AES 密钥保留（设备级，与用户无关）。
  Future<void> clearUser(String accountId) async {
    await _db.clearUser(accountId);
    await _prefs.clearUserKv(accountId);
  }
}
