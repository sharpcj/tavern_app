import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/profile_providers.dart';
import '../data/profile_models.dart';

/// 同学通讯录列表页（对齐 Web ClassmateListPage）。
class ClassmateListPage extends ConsumerStatefulWidget {
  const ClassmateListPage({super.key});

  @override
  ConsumerState<ClassmateListPage> createState() => _ClassmateListPageState();
}

class _ClassmateListPageState extends ConsumerState<ClassmateListPage> {
  final _search = TextEditingController();
  final _city = TextEditingController();
  final _occupation = TextEditingController();
  List<ClassmateListItem> _items = [];
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  String? _error;

  // ── 本地缓存（离线兜底，仅第 1 页、无筛选条件、无 PII）──────────
  static const _entityType = 'classmates';
  static final _codec = CachedListCodec<ClassmateListItem>(
    toJson: (e) => e.toJson(),
    fromJson: ClassmateListItem.fromJson,
  );

  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  /// 是否为「默认列表」（无任何筛选条件），仅此场景命中缓存。
  bool get _isDefaultQuery =>
      _search.text.trim().isEmpty &&
      _city.text.trim().isEmpty &&
      _occupation.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() { _search.dispose(); _city.dispose(); _occupation.dispose(); super.dispose(); }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _page = page; _error = null; });

    // SWR 第一步：默认列表第 1 页先读本地缓存渲染（离线/弱网先出内容），命中即关 loading。
    final accountId = _accountId;
    final cacheable = _isDefaultQuery && page == 1;
    if (cacheable && _items.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedList<ClassmateListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: 'default',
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
      final resp = await ref.read(profileRepositoryProvider).fetchClassmates(
        search: _search.text.trim().isEmpty ? null : _search.text.trim(),
        city: _city.text.trim().isEmpty ? null : _city.text.trim(),
        occupation: _occupation.text.trim().isEmpty ? null : _occupation.text.trim(),
        page: page,
      );
      if (!mounted) return;
      setState(() { _items = resp.results; _total = resp.count; });
      // 仅默认列表第 1 页且已登录时回写缓存。
      if (cacheable && accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedList<ClassmateListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: 'default',
              items: resp.results,
              count: resp.count,
              codec: _codec,
            ));
      }
    } catch (e) {
      // 已有缓存内容时不覆盖为错误态，仅保留旧内容；无任何数据才显示错误。
      if (mounted && _items.isEmpty) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('同学通讯录')),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              Expanded(child: TextField(controller: _search, decoration: const InputDecoration(hintText: '搜索姓名/城市/行业'))),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: () => _load(), child: const Text('搜索')),
            ]),
          ),
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _city, decoration: const InputDecoration(hintText: '城市'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _occupation, decoration: const InputDecoration(hintText: '行业'))),
              const SizedBox(width: 12),
            ],
          ),
          Expanded(
            child: _loading && _items.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : (_error != null && _items.isEmpty)
                    ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load(page: _page))
                    : _items.isEmpty
                    ? const Center(child: Text('暂无同学', style: TextStyle(color: AppColors.textSecondary)))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        itemCount: _items.length,
                        itemBuilder: (_, i) {
                          final c = _items[i];
                          return ListTile(
                            leading: UserAvatar(src: c.avatarUrl, size: 40),
                            title: Text(c.realName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text('${c.nickname.isNotEmpty ? '${c.nickname} · ' : ''}${c.city} ${c.occupation}'),
                            trailing: Text(c.birthdayMonth != null ? '${c.birthdayMonth} 月' : '-', style: const TextStyle(color: AppColors.textSecondary)),
                            onTap: () => context.push(AppRoutes.classmateOf(c.accountId)),
                          );
                        },
                      ),
          ),
          if (_total > 20)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (_page > 1) TextButton(onPressed: () => _load(page: _page - 1), child: const Text('上一页')),
                Text('第 $_page 页', style: const TextStyle(color: AppColors.textSecondary)),
                if (_page * 20 < _total) TextButton(onPressed: () => _load(page: _page + 1), child: const Text('下一页')),
              ]),
            ),
        ]),
      ),
    );
  }
}
