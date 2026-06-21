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
import '../application/activities_providers.dart';
import '../data/activity_models.dart';

/// 活动列表页（对齐 Web ActivityListPage）。
class ActivityListPage extends ConsumerStatefulWidget {
  const ActivityListPage({super.key});

  @override
  ConsumerState<ActivityListPage> createState() => _ActivityListPageState();
}

class _ActivityListPageState extends ConsumerState<ActivityListPage> {
  List<ActivityListItem> _items = [];
  String _statusFilter = '';
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  String? _error;

  // ── 本地缓存（离线兜底，仅第 1 页）────────────────────────
  static const _entityType = 'activities';
  static final _codec = CachedListCodec<ActivityListItem>(
    toJson: (item) => item.toJson(),
    fromJson: ActivityListItem.fromJson,
  );

  /// 缓存键：按状态过滤区分（空=全部）。
  String get _cacheKey => 'list:${_statusFilter.isEmpty ? 'all' : _statusFilter}';

  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _page = page; _error = null; });

    // SWR 第一步：仅第 1 页时先读本地缓存渲染（离线 / 弱网先出内容）。
    final accountId = _accountId;
    if (page == 1 && _items.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedList<ActivityListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              codec: _codec,
            );
        if (cached != null && cached.items.isNotEmpty && mounted) {
          setState(() {
            _items = cached.items;
            _total = cached.count;
            _loading = false; // 已有内容可见，不再转圈
          });
        }
      } catch (_) {
        // 缓存读取失败忽略，走网络。
      }
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      final resp = await ref.read(activitiesRepositoryProvider).fetchList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            page: page,
          );
      if (!mounted) return;
      setState(() { _items = resp.results; _total = resp.count; });
      // 回写第 1 页缓存（用户已登录时）。
      if (page == 1 && accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedList<ActivityListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              items: resp.results,
              count: resp.count,
              codec: _codec,
            ));
      }
    } catch (e) {
      // 已有缓存内容时不覆盖为错误态，保留旧内容；无任何数据才显示错误。
      if (mounted && _items.isEmpty) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('班级活动'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.activityCreate),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('发起'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _statusChips(),
            Expanded(
              child: _loading && _items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : (_error != null && _items.isEmpty)
                      ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load(page: _page))
                      : _items.isEmpty
                      ? const Center(child: Text('暂无活动', style: TextStyle(color: AppColors.textSecondary)))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                          itemCount: _items.length,
                          itemBuilder: (_, i) => _card(_items[i]),
                        ),
            ),
            if (_total > 20)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_page > 1) TextButton(onPressed: () => _load(page: _page - 1), child: const Text('上一页')),
                    Text('第 $_page 页', style: const TextStyle(color: AppColors.textSecondary)),
                    if (_page * 20 < _total) TextButton(onPressed: () => _load(page: _page + 1), child: const Text('下一页')),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusChips() {
    final filters = [('', '全部'), ('open', '报名中'), ('closed', '已截止'), ('finished', '已结束')];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final (v, l) = filters[i];
          final sel = v == _statusFilter;
          return ChoiceChip(
            label: Text(l),
            selected: sel,
            onSelected: (_) { _statusFilter = v; _load(); },
            showCheckmark: false,
            selectedColor: AppColors.primary.withValues(alpha: 0.12),
            labelStyle: TextStyle(color: sel ? AppColors.primary : AppColors.textSecondary, fontWeight: sel ? FontWeight.w600 : FontWeight.normal),
          );
        },
      ),
    );
  }

  Widget _card(ActivityListItem a) {
    final typeColor = a.activityType == 'gathering' ? AppColors.success : a.activityType == 'voting' ? AppColors.warning : AppColors.info;
    final statusColor = a.status == 'open' ? AppColors.success : a.status == 'closed' ? AppColors.info : a.status == 'cancelled' ? AppColors.danger : AppColors.textSecondary;
    return GestureDetector(
      onTap: () => context.push(AppRoutes.activityOf(a.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _t(a.activityTypeDisplay, typeColor), const SizedBox(width: 8),
              _t(a.statusDisplay, statusColor), const SizedBox(width: 8),
              Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
            ]),
            const SizedBox(height: 6),
            Text('发起人：${a.initiatorName}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            if (a.location.isNotEmpty) Text('地点：${a.location}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            if (a.startTime != null) Text('时间：${TimeFormat.short(a.startTime)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            if (a.activityType == 'gathering') Text('${a.signupCount} 人已报名', style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _t(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
      );
}
