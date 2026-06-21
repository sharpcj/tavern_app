import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/announcements_providers.dart';
import '../data/announcement_models.dart';

/// 公告列表页（对齐 Web AnnouncementListPage）。
class AnnouncementListPage extends ConsumerStatefulWidget {
  const AnnouncementListPage({super.key});
  @override
  ConsumerState<AnnouncementListPage> createState() => _AnnouncementListPageState();
}

class _AnnouncementListPageState extends ConsumerState<AnnouncementListPage> {
  List<AnnouncementListItem> _items = [];
  bool _loading = false;
  String? _error;

  // ── 本地缓存（离线兜底，仅第 1 页）────────────────────────
  static const _entityType = 'announcements';
  static final _codec = CachedListCodec<AnnouncementListItem>(
    toJson: (item) => item.toJson(),
    fromJson: AnnouncementListItem.fromJson,
  );

  String get _cacheKey => 'list:all';

  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _error = null; });

    // SWR 第一步：先读本地缓存渲染（离线 / 弱网先出内容）。
    final accountId = _accountId;
    if (page == 1 && _items.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedList<AnnouncementListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              codec: _codec,
            );
        if (cached != null && cached.items.isNotEmpty && mounted) {
          setState(() {
            _items = cached.items;
            _loading = false;
          });
        }
      } catch (_) {
        // 缓存读取失败忽略，走网络。
      }
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      final resp = await ref.read(announcementsRepositoryProvider).fetchList(page: page);
      if (!mounted) return;
      setState(() => _items = resp.results);
      // 回写第 1 页缓存（用户已登录时）。
      if (page == 1 && accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedList<AnnouncementListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              items: resp.results,
              count: resp.count,
              codec: _codec,
            ));
      }
    } catch (e) {
      // 已有缓存内容时不覆盖为错误态；无任何数据才显示错误。
      if (mounted && _items.isEmpty) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isMod = ref.read(authProvider).isModeratorOrAbove;
    return Scaffold(
      appBar: AppBar(
        title: const Text('公告'),
        actions: [
          if (isMod)
            TextButton.icon(onPressed: () => context.push(AppRoutes.announcementCreate), icon: const Icon(Icons.add, size: 18), label: const Text('发布')),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : SafeArea(
        child: (_error != null && _items.isEmpty)
            ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load())
            : _items.isEmpty
            ? const Center(child: Text('暂无公告', style: TextStyle(color: AppColors.textSecondary)))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: _items.length,
                itemBuilder: (_, i) {
                  final a = _items[i];
                  return GestureDetector(
                    onTap: () => context.push(AppRoutes.announcementOf(a.id)),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          if (a.isPinned) _t('置顶', AppColors.danger, m: const EdgeInsets.only(right: 6)),
                          if (a.requireReadConfirm) _t(a.isRead ? '已确认' : '待确认', a.isRead ? AppColors.success : AppColors.warning, m: const EdgeInsets.only(right: 6)),
                          Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600))),
                        ]),
                        const SizedBox(height: 4),
                        Text('${a.publisherName} · ${TimeFormat.short(a.createdAt)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        if (a.expiresAt != null) Text('有效期至：${TimeFormat.short(a.expiresAt)}', style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _t(String text, Color color, {EdgeInsetsGeometry? m}) => Container(
        margin: m, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)));
}
