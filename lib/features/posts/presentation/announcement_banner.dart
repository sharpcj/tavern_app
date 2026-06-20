import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../data/post_models.dart';

/// 公告横幅（对齐 Web AnnouncementBanner）。
///
/// 仅动态列表页顶部展示：拉取公告列表(page_size=50)，按 created_at 降序取前 3 条；
/// 收到 announcement.created / notification.created 实时事件时重新加载；无公告则整体不显示。
class AnnouncementBanner extends ConsumerStatefulWidget {
  const AnnouncementBanner({super.key});

  @override
  ConsumerState<AnnouncementBanner> createState() => _AnnouncementBannerState();
}

class _AnnouncementBannerState extends ConsumerState<AnnouncementBanner> {
  List<AnnouncementBannerItem> _items = [];
  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _sub = ref.listenManual(realtimeEventStreamProvider, (prev, next) {
      final ev = next.value;
      if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.announcementCreated ||
          ev.typeEnum == RealtimeEventType.notificationCreated) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final dio = ref.read(dioClientProvider).dio;
      final resp = await dio.get<dynamic>('/v1/announcements/',
          queryParameters: {'page': 1, 'page_size': 50});
      final data = resp.data;
      final raw = (data is Map<String, dynamic> ? data['results'] : data) as List<dynamic>? ?? [];
      final list = raw
          .whereType<Map<String, dynamic>>()
          .map(AnnouncementBannerItem.fromJson)
          .toList()
        ..sort((a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''));
      if (mounted) setState(() => _items = list.take(3).toList());
    } catch (_) {
      // 横幅加载失败静默忽略，不影响动态列表。
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bannerBackground,
        border: Border.all(color: AppColors.bannerBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('最新公告',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              GestureDetector(
                onTap: () => context.push(AppRoutes.announcements),
                child: const Text('查看全部', style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ),
            ],
          ),
          for (var i = 0; i < _items.length; i++) _bannerItem(context, _items[i], i > 0),
        ],
      ),
    );
  }

  Widget _bannerItem(BuildContext context, AnnouncementBannerItem item, bool withDivider) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.announcementOf(item.id)),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: withDivider
            ? const BoxDecoration(border: Border(top: BorderSide(color: AppColors.bannerDivider)))
            : null,
        child: Row(
          children: [
            _tag(item.isPinned ? '置顶' : '公告', item.isPinned ? AppColors.danger : AppColors.info),
            const SizedBox(width: 8),
            Expanded(
              child: Text(item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            ),
            if (item.requireReadConfirm && !item.isRead) ...[
              const SizedBox(width: 8),
              _tag('待确认', AppColors.warning),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}
