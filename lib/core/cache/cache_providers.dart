import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'cache_store.dart';
import 'crypto/cache_cipher.dart';
import '../providers.dart';

/// 本地缓存数据库（异步初始化，需在 main 中 override 为已就绪实例）。
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('databaseProvider must be overridden in main()');
});

/// 敏感字段加密器。
final cacheCipherProvider = Provider<CacheCipher>((ref) => CacheCipher());

/// 缓存高层封装（实体读写 + KV + 登出清理）。
final cacheStoreProvider = Provider<CacheStore>((ref) {
  return CacheStore(
    database: ref.watch(databaseProvider),
    cipher: ref.watch(cacheCipherProvider),
    prefs: ref.watch(prefsStorageProvider),
  );
});
