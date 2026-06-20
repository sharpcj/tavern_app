import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../../features/auth/application/auth_notifier.dart';
import 'realtime_event.dart';
import 'realtime_service.dart';

/// 实时服务单例。
final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final service = PollingRealtimeService(
    dioClient: ref.watch(dioClientProvider),
    prefs: ref.watch(prefsStorageProvider),
  );

  // 跟随 auth 状态：满足准入则 start，否则 stop。
  ref.listen<AuthState>(authProvider, (prev, next) {
    if (next.canUseRealtime) {
      service.start();
    } else {
      service.stop();
    }
  });

  ref.onDispose(service.dispose);
  return service;
});

/// 触发 realtimeServiceProvider 初始化的便捷 provider（在根 widget watch）。
final realtimeBootstrapProvider = Provider<void>((ref) {
  final auth = ref.watch(authProvider);
  final service = ref.watch(realtimeServiceProvider);
  if (auth.canUseRealtime) {
    service.start();
  } else {
    service.stop();
  }
});

/// 实时事件流（各页面订阅自己关心的事件类型做局部刷新）。
final realtimeEventStreamProvider = StreamProvider<RealtimeEvent>((ref) {
  return ref.watch(realtimeServiceProvider).events;
});
