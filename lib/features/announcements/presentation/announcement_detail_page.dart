import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/announcements_providers.dart';
import '../data/announcement_models.dart';

/// 公告详情页（对齐 Web AnnouncementDetailPage）。
class AnnouncementDetailPage extends ConsumerStatefulWidget {
  const AnnouncementDetailPage({super.key, required this.announcementId});
  final int announcementId;

  @override
  ConsumerState<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends ConsumerState<AnnouncementDetailPage> {
  AnnouncementDetail? _d;
  bool _loading = true;

  // ── 本地缓存（SWR，单实体，无 PII）────
  static const _entityType = 'announcement_detail';
  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final accountId = _accountId;
    // SWR 第一步：先读本地缓存渲染。
    if (accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedEntity<AnnouncementDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.announcementId.toString(),
              fromJson: AnnouncementDetail.fromJson,
            );
        if (cached != null && mounted) {
          setState(() { _d = cached; _loading = false; });
        }
      } catch (_) {/* 缓存读取失败忽略，走网络 */}
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      _d = await ref.read(announcementsRepositoryProvider).fetchDetail(widget.announcementId);
      if (mounted) setState(() {});
      if (accountId != null && accountId.isNotEmpty && _d != null) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<AnnouncementDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.announcementId.toString(),
              entityId: widget.announcementId.toString(),
              item: _d!,
              toJson: (i) => i.toJson(),
            ));
      }
    }
    catch (_) {/* 网络失败时保留已渲染的缓存内容 */}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmRead() async {
    try {
      _d = await ref.read(announcementsRepositoryProvider).confirmRead(widget.announcementId);
      if (mounted) { setState(() {}); AppSnackbar.success(context, '已确认阅读'); }
      final accountId = _accountId;
      if (accountId != null && accountId.isNotEmpty && _d != null) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<AnnouncementDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.announcementId.toString(),
              entityId: widget.announcementId.toString(),
              item: _d!,
              toJson: (i) => i.toJson(),
            ));
      }
    } catch (_) { if (mounted) AppSnackbar.error(context, '操作失败'); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('公告详情')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _d == null
          ? const Center(child: Text('公告不存在'))
          : SafeArea(child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_d!.isPinned) _t('置顶', AppColors.danger),
                Text(_d!.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('发布人：${_d!.publisherName} · ${TimeFormat.short(_d!.createdAt)}',
                    style: const TextStyle(color: AppColors.textSecondary)),
                if (_d!.expiresAt != null) Text('有效期至：${TimeFormat.short(_d!.expiresAt)}',
                    style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Text(_d!.content, style: const TextStyle(height: 1.8, color: AppColors.textContent)),
                const SizedBox(height: 24),
                if (_d!.requireReadConfirm && !_d!.isRead)
                  SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _confirmRead, child: const Text('确认已读'))),
                const SizedBox(height: 8),
                OutlinedButton(onPressed: () => context.pop(), child: const Text('返回')),
              ]),
            )),
    );
  }

  Widget _t(String text, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)));
}
