import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/posts_providers.dart';
import '../data/post_models.dart';
import 'announcement_banner.dart';

/// 动态列表页 / 首页（对齐 Web PostListPage）。
class PostListPage extends ConsumerStatefulWidget {
  const PostListPage({super.key});

  @override
  ConsumerState<PostListPage> createState() => _PostListPageState();
}

class _PostListPageState extends ConsumerState<PostListPage> {
  final _scrollController = ScrollController();
  final List<PostListItem> _posts = [];

  String _category = ''; // 空=全部
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  bool _loadingMore = false;
  bool _initialized = false;
  String? _error; // 首屏加载失败（含断网）原因，非空时显示错误态 + 重试
  int _pendingNewCount = 0;

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  // ── 本地缓存（离线兜底，仅第 1 页）────────────────────────
  static const _entityType = 'posts';
  static final _codec = CachedListCodec<PostListItem>(
    toJson: (item) => item.toJson(),
    fromJson: PostListItem.fromJson,
  );

  /// 缓存键：按分类区分（空=全部）。
  String get _cacheKey => 'list:${_category.isEmpty ? 'all' : _category}';

  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirst());
    _sub = ref.listenManual(realtimeEventStreamProvider, (prev, next) {
      final ev = next.value;
      if (ev == null) return;
      _onRealtimeEvent(ev);
    });
  }

  @override
  void dispose() {
    _sub?.close();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  void _onRealtimeEvent(RealtimeEvent ev) {
    final myAccountId = ref.read(authProvider).currentUser?.accountId;
    switch (ev.typeEnum) {
      case RealtimeEventType.postCreated:
        final author = ev.payload['author_account_id'];
        if (author != null && author == myAccountId) {
          _refreshToFirst(showLoading: false); // 自己发的直接刷新
        } else {
          if (mounted) setState(() => _pendingNewCount += 1);
        }
        break;
      case RealtimeEventType.postUpdated:
      case RealtimeEventType.commentCreated:
        _silentReloadCurrent();
        break;
      default:
        break;
    }
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _page = 1;

    // SWR 第一步：先读本地缓存渲染（离线 / 弱网先出内容），缓存命中即关 loading。
    final accountId = _accountId;
    if (_posts.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedList<PostListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              codec: _codec,
            );
        if (cached != null && cached.items.isNotEmpty && mounted) {
          setState(() {
            _posts
              ..clear()
              ..addAll(cached.items);
            _total = cached.count;
            _initialized = true;
            _loading = false; // 已有内容可见，不再转圈
          });
        }
      } catch (_) {
        // 缓存读取失败忽略，走网络。
      }
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      final resp = await ref.read(postsRepositoryProvider).fetchPosts(
            category: _category.isEmpty ? null : _category,
            page: 1,
            pageSize: AppConfig.defaultPageSize,
          );
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(resp.results);
        _total = resp.count;
        _initialized = true;
      });
      // 回写第 1 页缓存（用户已登录时）。
      if (accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedList<PostListItem>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: _cacheKey,
              items: resp.results,
              count: resp.count,
              codec: _codec,
            ));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initialized = true;
          // 已有缓存内容时不覆盖为错误态，仅保留旧内容；无任何数据才显示错误。
          if (_posts.isEmpty) _error = asApiException(e).message;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshToFirst({bool showLoading = true}) async {
    _pendingNewCount = 0;
    await _loadFirst();
  }

  /// 静默重载当前已加载的页数（不打断滚动），用于 post.updated/comment.created。
  Future<void> _silentReloadCurrent() async {
    try {
      final resp = await ref.read(postsRepositoryProvider).fetchPosts(
            category: _category.isEmpty ? null : _category,
            page: 1,
            pageSize: AppConfig.defaultPageSize,
          );
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(resp.results);
        _total = resp.count;
        _page = 1;
      });
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading) return;
    if (_posts.length >= _total) return; // 没有更多
    setState(() => _loadingMore = true);
    try {
      final next = _page + 1;
      final resp = await ref.read(postsRepositoryProvider).fetchPosts(
            category: _category.isEmpty ? null : _category,
            page: next,
            pageSize: AppConfig.defaultPageSize,
          );
      if (!mounted) return;
      setState(() {
        _page = next;
        _posts.addAll(resp.results);
        _total = resp.count;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _changeCategory(String cat) {
    setState(() {
      _category = cat;
      _pendingNewCount = 0;
    });
    _loadFirst();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('班级动态'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.postCreate),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('发布'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _categoryFilter(),
            if (_pendingNewCount > 0) _newPostAlert(),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _categoryFilter() {
    final cats = [('', '全部'), ...PostCategory.values.map((c) => (c.value, c.label))];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (value, label) = cats[i];
          final selected = value == _category;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => _changeCategory(value),
            showCheckmark: false,
            selectedColor: AppColors.primary.withValues(alpha: 0.12),
            labelStyle: TextStyle(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          );
        },
      ),
    );
  }

  Widget _newPostAlert() {
    return GestureDetector(
      onTap: () => _refreshToFirst(),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.arrow_upward, size: 16, color: AppColors.success),
            const SizedBox(width: 8),
            Text('有 $_pendingNewCount 条新动态，点击刷新查看',
                style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading && _posts.isEmpty) return const LoadingIndicator();
    // 首屏加载失败且无任何数据：显示错误态 + 重试，而非误导性的「还没有动态」空态。
    if (_error != null && _posts.isEmpty) {
      return ErrorRetry(
        message: _error!,
        icon: Icons.wifi_off_rounded,
        onRetry: _loadFirst,
      );
    }
    return RefreshIndicator(
      onRefresh: () => _refreshToFirst(showLoading: false),
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const AnnouncementBanner(),
          if (_initialized && _posts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: EmptyState(message: '还没有动态，来发布第一条吧'),
            ),
          ..._posts.map(_postCard),
          if (_loadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
        ],
      ),
    );
  }

  Widget _postCard(PostListItem post) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.postOf(post.id)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (post.isPinned) ...[
                  _tag('置顶', AppColors.danger),
                  const SizedBox(width: 8),
                ],
                Text(post.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(TimeFormat.short(post.createdAt),
                      style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                ),
                _tag(post.categoryDisplay, AppColors.info),
              ],
            ),
            const SizedBox(height: 8),
            Text(truncateText(post.content, 200),
                style: const TextStyle(color: AppColors.textContent, height: 1.7)),
            if (post.images.isNotEmpty) ...[
              const SizedBox(height: 12),
              _thumbs(post.images),
            ],
            const SizedBox(height: 12),
            Text('${post.commentCount} 条评论',
                style: const TextStyle(fontSize: 13, color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }

  Widget _thumbs(List<String> images) {
    final shown = images.take(3).toList();
    return Row(
      children: [
        for (final url in shown)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                width: 100,
                height: 70,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 100,
                  height: 70,
                  color: AppColors.avatarPlaceholderBg,
                  child: const Icon(Icons.broken_image_outlined, color: AppColors.textTertiary),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tag(String text, Color color) {
    if (text.isEmpty) return const SizedBox.shrink();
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
