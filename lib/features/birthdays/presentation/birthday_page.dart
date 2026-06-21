import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/models/paginated.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/report_button.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/birthdays_providers.dart';
import '../data/birthday_models.dart';

/// 生日祝福页（对齐 Web BirthdayPage）：本月生日同学 + 祝福表单 + 祝福留言列表。
class BirthdayPage extends ConsumerStatefulWidget {
  const BirthdayPage({super.key});
  @override
  ConsumerState<BirthdayPage> createState() => _BirthdayPageState();
}

class _BirthdayPageState extends ConsumerState<BirthdayPage> {
  final _scrollController = ScrollController();
  List<BirthdayClassmate> _bd = [];
  List<BirthdayWish> _wishes = [];
  Set<String> _selected = {};
  final _content = TextEditingController();
  DisplayMode _mode = DisplayMode.realName;
  bool _loading = true;
  bool _submitting = false;
  bool _loadingMoreWishes = false;
  int _wishPage = 1;
  int _wishTotal = 0;
  String _quickSel = '';
  String? _error;

  // ── 本地缓存（离线兜底，双数据源各存一行）────────────────
  static const _entityType = 'birthdays';
  static final _bdCodec = CachedListCodec<BirthdayClassmate>(
    toJson: (i) => i.toJson(),
    fromJson: BirthdayClassmate.fromJson,
  );
  static final _wishCodec = CachedListCodec<BirthdayWish>(
    toJson: (i) => i.toJson(),
    fromJson: BirthdayWish.fromJson,
  );
  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  static const _quickWishes = [
    '愿你新的一岁平安顺遂，日子明亮又自在。',
    '生日快乐，愿每一个小愿望都慢慢实现。',
    '祝你一路有光，所遇皆暖，所行皆坦。',
    '愿今天的快乐延续到往后的每一天。',
    '新的一岁，愿你有热爱、有收获，也有好好休息的余地。',
    '祝你生日快乐，生活有惊喜，心里有底气。',
    '愿这一岁比上一岁更从容，也更接近想成为的自己。',
    '祝福送到，愿你健康、开心、被生活温柔以待。',
    '愿你新的一岁，眼里有星河，身边有良友。',
    '生日快乐，愿岁月不负努力，也不缺温柔。',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _content.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      _loadMoreWishes();
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });

    // SWR 第一步：先读本地缓存渲染（离线 / 弱网先出内容）。
    final accountId = _accountId;
    if (_bd.isEmpty && _wishes.isEmpty && accountId != null && accountId.isNotEmpty) {
      try {
        final store = ref.read(cacheStoreProvider);
        final cachedBd = await store.readCachedList<BirthdayClassmate>(
          ownerAccountId: accountId, entityType: _entityType, cacheKey: 'current-month', codec: _bdCodec);
        final cachedWishes = await store.readCachedList<BirthdayWish>(
          ownerAccountId: accountId, entityType: _entityType, cacheKey: 'wishes', codec: _wishCodec);
        if (mounted && ((cachedBd?.items.isNotEmpty ?? false) || (cachedWishes?.items.isNotEmpty ?? false))) {
          setState(() {
            if (cachedBd != null) _bd = cachedBd.items;
            if (cachedWishes != null) _wishes = cachedWishes.items;
            _loading = false; // 已有内容可见，不再转圈
          });
        }
      } catch (_) {
        // 缓存读取失败忽略，走网络。
      }
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      final repo = ref.read(birthdaysRepositoryProvider);
      final results = await Future.wait([
        repo.fetchCurrentMonth(),
        repo.fetchWishes(page: 1, pageSize: AppConfig.defaultPageSize),
      ]);
      if (!mounted) return;
      final bd = results[0] as List<BirthdayClassmate>;
      final wishesPage = results[1] as Paginated<BirthdayWish>;
      setState(() {
        _bd = bd;
        _wishes = wishesPage.results;
        _wishPage = 1;
        _wishTotal = wishesPage.count;
      });
      if (accountId != null && accountId.isNotEmpty) {
        final store = ref.read(cacheStoreProvider);
        unawaited(store.writeCachedList<BirthdayClassmate>(
          ownerAccountId: accountId, entityType: _entityType, cacheKey: 'current-month', items: bd, count: bd.length, codec: _bdCodec));
        unawaited(store.writeCachedList<BirthdayWish>(
          ownerAccountId: accountId, entityType: _entityType, cacheKey: 'wishes', items: wishesPage.results, count: wishesPage.count, codec: _wishCodec));
      }
    } catch (e) {
      // 已有缓存内容时不覆盖为错误态，仅在无任何数据时显示错误。
      if (mounted && _bd.isEmpty && _wishes.isEmpty) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  /// 触底加载更多祝福留言（累加，对齐动态页）。
  Future<void> _loadMoreWishes() async {
    if (_loadingMoreWishes || _loading) return;
    if (_wishes.length >= _wishTotal) return; // 没有更多
    setState(() => _loadingMoreWishes = true);
    try {
      final next = _wishPage + 1;
      final resp = await ref.read(birthdaysRepositoryProvider).fetchWishes(
            page: next,
            pageSize: AppConfig.defaultPageSize,
          );
      if (!mounted) return;
      setState(() {
        _wishPage = next;
        _wishes.addAll(resp.results);
        _wishTotal = resp.count;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingMoreWishes = false);
    }
  }

  void _toggle(String id) => setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id));

  Future<void> _submit() async {
    if (_content.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入祝福内容'); return; }
    setState(() => _submitting = true);
    try {
      await ref.read(birthdaysRepositoryProvider).createWish(
        recipientIds: _selected.toList(), content: _content.text.trim(), displayMode: _mode.value);
      if (!mounted) return;
      AppSnackbar.success(context, '祝福已发布');
      _content.clear(); _quickSel = '';
      final page = await ref.read(birthdaysRepositoryProvider).fetchWishes(
            page: 1,
            pageSize: AppConfig.defaultPageSize,
          );
      if (mounted) {
        setState(() {
          _wishes = page.results;
          _wishPage = 1;
          _wishTotal = page.count;
        });
      }
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('发布失败')); }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('生日祝福')),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : (_error != null && _bd.isEmpty && _wishes.isEmpty)
          ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: _load)
          : SafeArea(
        child: SingleChildScrollView(controller: _scrollController, padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('这里只展示本月生日同学和生日月份，不展示出生年份和具体日期。祝福内容公开在班级内部。', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          Text('本月生日同学', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          if (_bd.isEmpty) const Text('本月暂无同学开启生日展示', style: TextStyle(color: AppColors.textSecondary)),
          ..._bd.map((c) => GestureDetector(
                onTap: () => _toggle(c.accountId),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _selected.contains(c.accountId) ? AppColors.selectedBackground : AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _selected.contains(c.accountId) ? AppColors.selectedBorder : AppColors.border),
                  ),
                  child: Row(children: [
                    UserAvatar(src: c.avatarUrl, size: 48), const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${c.birthdayMonth} 月生日${c.city.isNotEmpty ? ' · ${c.city}' : ''}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ])),
                    if (_selected.contains(c.accountId)) const Icon(Icons.check_circle, color: AppColors.selectedBorder),
                  ]),
                ),
              )),
          const Divider(height: 32),
          Text('送上祝福', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const Text('不选择具体同学时，祝福会发布给"本月生日同学"，不会产生定向通知。', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _quickSel == '' ? null : _quickSel,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
            selectedItemBuilder: (context) => [
              const Text('选择一条默认祝福语，或直接手动输入', maxLines: 1, overflow: TextOverflow.ellipsis),
              ..._quickWishes.map((w) => Text(w, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
            items: [const DropdownMenuItem(value: '', child: Text('选择一条默认祝福语，或直接手动输入', maxLines: 1, overflow: TextOverflow.ellipsis)), ..._quickWishes.map((w) => DropdownMenuItem(value: w, child: Text(w, maxLines: 2, overflow: TextOverflow.ellipsis)))],
            onChanged: (v) => setState(() { if (v != null && v.isNotEmpty) { _content.text = v; _quickSel = v; } }),
          ),
          const SizedBox(height: 10),
          TextField(controller: _content, maxLines: 3, decoration: const InputDecoration(hintText: '写一句生日祝福')),
          const SizedBox(height: 8),
          _modeRow(),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _submitting ? null : _submit, child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('发布祝福'))),
          const Divider(height: 32),
          Text('祝福留言', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          if (_wishes.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('暂无祝福留言', style: TextStyle(color: AppColors.textSecondary))),
          ..._wishes.map((w) => Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
                    Text(w.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('祝 ${w.recipientName}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    Text(TimeFormat.short(w.createdAt), style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                  ]),
                  const SizedBox(height: 4),
                  Text(w.content, style: const TextStyle(height: 1.7)),
                  ReportButton(targetType: ReportTargetType.birthdayWish, objectId: w.id),
                ]),
              )),
          if (_loadingMoreWishes)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
            ),
        ])),
      ),
    );
  }

  Widget _modeRow() => Row(children: DisplayMode.values.map((m) => Expanded(child: RadioListTile<DisplayMode>(title: Text(m.label, style: const TextStyle(fontSize: 13)), value: m, groupValue: _mode, onChanged: (v) => setState(() => _mode = v ?? DisplayMode.realName), dense: true, contentPadding: EdgeInsets.zero))).toList());
}
