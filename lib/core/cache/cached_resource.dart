import 'cache_store.dart';

/// SWR（stale-while-revalidate）缓存编排辅助。
///
/// 设计为「薄辅助」而非接管数据流：列表页仍是 ConsumerStatefulWidget 自持 `_posts`、
/// 自己 try/catch 直连 repository。本类只提供「读缓存列表 / 写缓存列表 / 读写单实体」
/// 的便捷方法，UI 在 `_loadFirst()` 里：先 readCachedList 渲染 → 再 fetch 覆盖并 writeCachedList。
///
/// 约定：
/// - 列表只缓存第 1 页（离线兜底），深层分页不缓存，避免膨胀。
/// - 列表项整体序列化为 `{'count': n, 'results': [...]}` 存一行。
/// - 含 PII 的实体走 writeEntity 的 sensitiveKeys 加密路径（详见 CacheStore）。
class CachedListCodec<T> {
  CachedListCodec({
    required this.toJson,
    required this.fromJson,
  });

  final Map<String, dynamic> Function(T item) toJson;
  final T Function(Map<String, dynamic> json) fromJson;
}

/// 缓存列表读取结果。
class CachedList<T> {
  CachedList({required this.items, required this.count, required this.updatedAt});
  final List<T> items;
  final int count;
  final int updatedAt;
}

extension CachedResource on CacheStore {
  /// 读取缓存的列表第 1 页。未命中返回 null。
  Future<CachedList<T>?> readCachedList<T>({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
    required CachedListCodec<T> codec,
  }) async {
    final entity = await readEntity(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      cacheKey: cacheKey,
    );
    if (entity == null) return null;
    final raw = entity.json['results'];
    if (raw is! List) return null;
    final items = raw
        .whereType<Map<String, dynamic>>()
        .map(codec.fromJson)
        .toList(growable: false);
    final count = entity.json['count'] as int? ?? items.length;
    return CachedList<T>(items: items, count: count, updatedAt: entity.updatedAt);
  }

  /// 写入列表第 1 页缓存（覆盖）。仅在 page==1 时调用。
  Future<void> writeCachedList<T>({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
    required List<T> items,
    required int count,
    required CachedListCodec<T> codec,
    int keep = 50,
  }) async {
    await writeEntity(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      cacheKey: cacheKey,
      json: {
        'count': count,
        'results': items.map(codec.toJson).toList(growable: false),
      },
      keep: keep,
    );
  }

  /// 读取单个缓存实体并反序列化为 [T]。未命中 / 解密失败返回 null。
  ///
  /// [sensitiveKeys] 指定 PII 字段（如 phone/wechat/email），读出后解密合并。
  Future<T?> readCachedEntity<T>({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final entity = await readEntity(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      cacheKey: cacheKey,
    );
    if (entity == null) return null;
    try {
      return fromJson(entity.json);
    } catch (_) {
      return null;
    }
  }

  /// 写入单个缓存实体。[sensitiveKeys] 中的字段加密存 payload_enc。
  Future<void> writeCachedEntity<T>({
    required String ownerAccountId,
    required String entityType,
    required String cacheKey,
    required T item,
    required Map<String, dynamic> Function(T item) toJson,
    Set<String> sensitiveKeys = const {},
    String? entityId,
  }) async {
    await writeEntity(
      ownerAccountId: ownerAccountId,
      entityType: entityType,
      cacheKey: cacheKey,
      json: toJson(item),
      sensitiveKeys: sensitiveKeys,
      entityId: entityId,
    );
  }
}
