import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/notifications_providers.dart';
import '../data/notification_models.dart';

/// 系统通知中心页（对齐 Web NotificationsPage）。
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});
  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  List<NotificationItem> _items = [];
  int _unread = 0;
  bool _unreadOnly = false;
  bool _loading = true;
  String? _error;
  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  // ── 本地缓存（离线兜底，仅第 1 页）────────────────────────
  static const _entityType = 'notifications';
  static final _codec = CachedListCodec<NotificationItem>(
    toJson: (item) => item.toJson(),
    fromJson: NotificationItem.fromJson,
  );

  /// 缓存键：按是否只看未读区分。
  String get _cacheKey => 'list:${_unreadOnly ? 'unread' : 'all'}';

  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  /// 未读数 KV 键（按用户隔离）。
  static const _kvUnread = 'notifications.unread_count';

  @override
  void initState() {
    super.initState();
    _sub = ref.listenManual(realtimeEventStreamProvider, (p, n) {
      final ev = n.value; if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.notificationCreated || ev.typeEnum == RealtimeEventType.notificationRead) _load(showLoading: false);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() { _sub?.close(); super.dispose(); }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    setState(() => _error = null);

    // SWR 第一步：先读本地缓存渲染（离线 / 弱网先出内容）。
    final accountId = _accountId;
    if (_items.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedList<NotificationItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              codec: _codec,
            );
        if (cached != null && cached.items.isNotEmpty && mounted) {
          setState(() {
            _items = cached.items;
            _unread = ref.read(cacheStoreProvider).kvGetInt(accountId, _kvUnread) ?? _unread;
            _loading = false;
          });
        }
      } catch (_) {
        // 缓存读取失败忽略，走网络。
      }
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      final res = await ref.read(notificationsRepositoryProvider).fetchList(unreadOnly: _unreadOnly);
      if (!mounted) return;
      setState(() { _items = res.items; _unread = res.unreadCount; });
      // 回写第 1 页缓存与未读数（用户已登录时）。
      if (accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedList<NotificationItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              items: res.items,
              count: res.items.length,
              codec: _codec,
            ));
        unawaited(ref.read(cacheStoreProvider).kvSetInt(accountId, _kvUnread, res.unreadCount));
      }
    } catch (e) {
      // 已有缓存内容时不覆盖为错误态；无任何数据才显示错误。
      if (mounted && _items.isEmpty) setState(() => _error = asApiException(e).message);
    }
    if (mounted && showLoading) setState(() => _loading = false);
  }

  Future<void> _markRead(int id) async {
    await ref.read(notificationsRepositoryProvider).markRead(id);
    if (mounted) { AppSnackbar.success(context, '已标记为已读'); _load(); }
  }

  Future<void> _markAllRead() async {
    final n = await ref.read(notificationsRepositoryProvider).markAllRead();
    if (mounted) { AppSnackbar.success(context, '已标记 $n 条通知'); _load(); }
  }

  void _openNotification(NotificationItem item, {bool fromTap = false}) async {
    if (!item.isRead) {
      try { await ref.read(notificationsRepositoryProvider).markRead(item.id); }
      catch (_) {}
      setState(() { item = item.copyWith(isRead: true); _unread = (_unread - 1).clamp(0, _unread); });
    }
    if (item.targetUrl != null && fromTap) {
      context.push(item.targetUrl!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('通知中心')),
      body: SafeArea(child: Column(children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
          child: Row(children: [
            const Expanded(
              child: Text(
                '这里只展示系统通知，不支持私信、回复或聊天。',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(onPressed: _unread == 0 ? null : _markAllRead, child: const Text('全部已读', style: TextStyle(fontSize: 13))),
          ]),
        ),
        Row(children: [
          Expanded(child: _tab('全部', false)),
          Expanded(child: _tab('未读 ($_unread)', true)),
        ]),
        Expanded(child: _loading && _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : (_error != null && _items.isEmpty)
            ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load())
          : _items.isEmpty
            ? const Center(child: Text('暂无通知', style: TextStyle(color: AppColors.textSecondary)))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: _items.length,
                itemBuilder: (_, i) {
                  final item = _items[i];
                  return GestureDetector(
                    onTap: item.targetUrl != null ? () => _openNotification(item, fromTap: true) : null,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: item.isRead ? AppColors.cardBackground : AppColors.unreadHighlight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          _tag(item.isRead ? '已读' : '未读', item.isRead ? AppColors.info : AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                          Text(TimeFormat.full(item.createdAt), style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                        ]),
                        const SizedBox(height: 4),
                        Text(item.notificationTypeDisplay, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(item.content, style: const TextStyle(height: 1.6, color: AppColors.textContent)),
                        const SizedBox(height: 4),
                        Row(children: [
                          if (!item.isRead)
                            TextButton(style: _dense(), onPressed: () => _markRead(item.id), child: const Text('标记已读', style: TextStyle(fontSize: 12))),
                          if (item.targetUrl != null)
                            TextButton(style: _dense(), onPressed: () => _openNotification(item, fromTap: true), child: const Text('查看详情', style: TextStyle(fontSize: 12))),
                        ]),
                      ]),
                    ),
                  );
                },
              )),
      ])),
    );
  }

  Widget _tab(String label, bool isUnread) => GestureDetector(
        onTap: () { setState(() => _unreadOnly = isUnread); _load(showLoading: false); },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _unreadOnly == isUnread ? AppColors.primary : Colors.transparent, width: 2))),
          child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: _unreadOnly == isUnread ? AppColors.primary : AppColors.textSecondary)),
        ),
      );

  Widget _tag(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)));

  ButtonStyle _dense() => TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
}
