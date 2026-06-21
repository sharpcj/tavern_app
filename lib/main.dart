import 'dart:async';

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

  // 冷启动只做本地恢复（读 token + 缓存用户快照，毫秒级），保证首帧立即渲染开屏页。
  // /auth/me/ 的网络刷新放到后台异步执行，不阻塞首帧——否则弱网/服务器慢时
  // 会卡在系统启动图直到请求超时（receiveTimeout 10s）。
  await container.read(authProvider.notifier).bootstrapLocal();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TavernApp(),
    ),
  );

  // 首帧渲染后再在后台刷新当前用户（不阻塞启动；网络错误时保留缓存登录态）。
  unawaited(container.read(authProvider.notifier).refreshCurrentUser());
}
