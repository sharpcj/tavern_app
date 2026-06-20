import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'network/dio_client.dart';
import 'storage/prefs_storage.dart';
import 'storage/token_storage.dart';

/// Token 安全存储。
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// 轻量配置存储（异步初始化，需在 main 中 override 为已就绪实例）。
final prefsStorageProvider = Provider<PrefsStorage>((ref) {
  throw UnimplementedError('prefsStorageProvider must be overridden in main()');
});

/// dio 客户端（含 JWT 拦截器 + 401 刷新）。
///
/// onAuthFailure 在 AuthNotifier 初始化后通过 setter 注入，避免循环依赖。
final dioClientProvider = Provider<DioClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return DioClient(tokenStorage: tokenStorage);
});
