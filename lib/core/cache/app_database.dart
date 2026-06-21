import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'cache_tables.dart';

part 'app_database.g.dart';

/// 本地缓存数据库（结构化数据）。
///
/// 单文件 `tavern_cache.sqlite`，仅一张通用文档表 [CacheEntries]。
/// KV / 配置走 SharedPreferences，敏感凭证走 flutter_secure_storage，均不在此库内。
@DriftDatabase(tables: [CacheEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// 测试 / 自定义连接用。
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  /// 读取一条缓存。命中返回行，未命中返回 null。
  Future<CacheEntry?> readEntry({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
  }) {
    return (select(cacheEntries)
          ..where((t) =>
              t.ownerAccountId.equals(ownerAccountId) &
              t.entityType.equals(entityType) &
              t.cacheKey.equals(cacheKey)))
        .getSingleOrNull();
  }

  /// 写入 / 覆盖一条缓存（按主键 upsert）。
  Future<void> upsertEntry(CacheEntriesCompanion entry) {
    return into(cacheEntries).insertOnConflictUpdate(entry);
  }

  /// 删除某用户某类型下超量的旧行（LRU：按 updatedAt 升序保留最近 [keep] 条）。
  Future<int> trimEntityType({
    required String ownerAccountId,
    required String entityType,
    required int keep,
  }) async {
    // 找出需保留的最新 keep 条的最小 updatedAt 阈值之外的行并删除。
    final rows = await (select(cacheEntries)
          ..where((t) =>
              t.ownerAccountId.equals(ownerAccountId) &
              t.entityType.equals(entityType))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
    if (rows.length <= keep) return 0;
    final toDelete = rows.sublist(keep);
    var deleted = 0;
    for (final r in toDelete) {
      deleted += await (delete(cacheEntries)
            ..where((t) =>
                t.ownerAccountId.equals(r.ownerAccountId) &
                t.entityType.equals(r.entityType) &
                t.cacheKey.equals(r.cacheKey)))
          .go();
    }
    return deleted;
  }

  /// 清空某用户的全部缓存行（登出时调用）。
  Future<int> clearUser(String ownerAccountId) {
    return (delete(cacheEntries)
          ..where((t) => t.ownerAccountId.equals(ownerAccountId)))
        .go();
  }
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'tavern_cache');
}
