import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import '../config/app_config.dart';
import '../network/dio_client.dart';
import '../storage/prefs_storage.dart';
import 'realtime_event.dart';

/// 实时服务抽象。第一版默认实现为前台自适应短轮询；
/// 未来可加 SSE 实现，业务层订阅同样的事件流，无感切换。
abstract class RealtimeService {
  /// 广播事件流，各页订阅自己关心的类型做局部刷新。
  Stream<RealtimeEvent> get events;

  /// 启动（满足 认证 + 审核通过 + 账号正常 时调用）。
  void start();

  /// 停止（退出登录 / 失去准入资格时调用）。
  void stop();

  /// 立即补拉一次（回前台时调用）。
  Future<void> pollOnce();

  void dispose();
}

/// 前台自适应短轮询实现（复刻 Web useRealtimeEvents 语义）。
class PollingRealtimeService with WidgetsBindingObserver implements RealtimeService {
  PollingRealtimeService({
    required DioClient dioClient,
    required PrefsStorage prefs,
  })  : _dio = dioClient.dio,
        _prefs = prefs {
    WidgetsBinding.instance.addObserver(this);
  }

  final Dio _dio;
  final PrefsStorage _prefs;

  final StreamController<RealtimeEvent> _controller =
      StreamController<RealtimeEvent>.broadcast();

  Timer? _timer;
  bool _running = false;
  bool _foreground = true;
  bool _polling = false;

  @override
  Stream<RealtimeEvent> get events => _controller.stream;

  int get _cursor => _prefs.realtimeCursor;

  @override
  void start() {
    if (_running) return;
    _running = true;
    // 启动时若处于前台立即补拉一次并开始定时。
    if (_foreground) {
      pollOnce();
      _startTimer();
    }
  }

  @override
  void stop() {
    _running = false;
    _stopTimer();
  }

  void _startTimer() {
    _stopTimer();
    _timer = Timer.periodic(
      const Duration(milliseconds: AppConfig.realtimePollIntervalMs),
      (_) => pollOnce(),
    );
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<void> pollOnce() async {
    if (!_running || !_foreground || _polling) return;
    _polling = true;
    try {
      final resp = await _dio.get<Map<String, dynamic>>(
        '/v1/events/since/',
        queryParameters: {'cursor': _cursor},
      );
      final data = resp.data;
      if (data == null) return;
      final batch = RealtimeBatch.fromJson(data);
      var maxId = _cursor;
      for (final event in batch.results) {
        _controller.add(event);
        if (event.id > maxId) maxId = event.id;
      }
      // cursor 取 max(已处理 id, latest_cursor)，只增不减。
      final next = maxId > batch.latestCursor ? maxId : batch.latestCursor;
      await _prefs.setRealtimeCursor(next);
    } catch (_) {
      // 单次轮询失败静默忽略，下次 tick 或回前台自然恢复。
    } finally {
      _polling = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _foreground = true;
        if (_running) {
          // 回前台立即补拉一次再恢复定时。
          pollOnce();
          _startTimer();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _foreground = false;
        _stopTimer();
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTimer();
    _controller.close();
  }
}
