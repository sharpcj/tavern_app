import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/cache/app_database.dart';
import 'core/cache/cache_providers.dart';
import 'core/providers.dart';
import 'core/storage/prefs_storage.dart';
import 'features/auth/application/auth_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化中文日期格式化数据。
  await initializeDateFormatting('zh_CN', null);

  // 初始化轻量存储与本地缓存数据库。
  final prefs = await PrefsStorage.create();
  final database = AppDatabase();

  final container = ProviderContainer(
    overrides: [
      prefsStorageProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(database),
    ],
  );

  // 启动时加载本地 token 并尝试加载当前用户（与开屏动画并行）。
  await container.read(authProvider.notifier).bootstrap();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TavernApp(),
    ),
  );
}
