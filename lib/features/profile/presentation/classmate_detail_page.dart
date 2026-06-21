import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/profile_providers.dart';
import '../data/profile_models.dart';

/// 同学详情页（对齐 Web ClassmateDetailPage）。
class ClassmateDetailPage extends ConsumerStatefulWidget {
  const ClassmateDetailPage({super.key, required this.accountId});
  final String accountId;

  @override
  ConsumerState<ClassmateDetailPage> createState() => _ClassmateDetailPageState();
}

class _ClassmateDetailPageState extends ConsumerState<ClassmateDetailPage> {
  ClassmateDetail? _d;
  bool _loading = true;

  // ── 本地缓存（PII 加密路径：email/phone/wechat 加密存储）────
  static const _entityType = 'classmate_detail';
  static const _piiKeys = {'email', 'phone', 'wechat'};
  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final accountId = _accountId;
    // SWR 第一步：先读本地缓存渲染（PII 字段解密合并）。
    if (accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedEntity<ClassmateDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.accountId,
              fromJson: ClassmateDetail.fromJson,
            );
        if (cached != null && mounted) {
          setState(() { _d = cached; _loading = false; });
        }
      } catch (_) {/* 缓存读取失败忽略，走网络 */}
    }

    // SWR 第二步：拉网络覆盖并回写缓存（PII 加密）。
    try {
      final d = await ref.read(profileRepositoryProvider).fetchClassmateDetail(widget.accountId);
      if (!mounted) return;
      setState(() => _d = d);
      if (accountId != null && accountId.isNotEmpty) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<ClassmateDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.accountId,
              entityId: widget.accountId,
              item: d,
              toJson: (i) => i.toJson(),
              sensitiveKeys: _piiKeys,
            ));
      }
    } catch (_) {/* 网络失败时保留已渲染的缓存内容 */}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('同学详情')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _d == null
          ? const Center(child: Text('同学不存在', style: TextStyle(color: AppColors.textSecondary)))
          : SafeArea(child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  UserAvatar(src: _d!.avatarUrl, size: 64),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: _d!.realName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      if (_d!.nickname.isNotEmpty) TextSpan(text: '（${_d!.nickname}）', style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
                    ])),
                    Text('${_d!.city.isEmpty ? '未填写城市' : _d!.city} · ${_d!.occupation.isEmpty ? '未填写职业' : _d!.occupation}',
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ])),
                ]),
                const SizedBox(height: 20),
                _section('基本信息', [
                  _ri('城市', _d!.city.isEmpty ? '-' : _d!.city),
                  _ri('职业/行业', _d!.occupation.isEmpty ? '-' : _d!.occupation),
                  _ri('生日月份', _d!.birthdayMonth != null ? '${_d!.birthdayMonth} 月' : '未填写'),
                  _ri('个人简介', _d!.bio.isEmpty ? '暂无简介' : _d!.bio),
                ]),
                const SizedBox(height: 16),
                _section('联系方式', [
                  _ri('邮箱', _d!.email ?? '未公开'),
                  _ri('手机号', _d!.phone ?? '未公开'),
                  _ri('微信号', _d!.wechat ?? '未公开'),
                ]),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('返回通讯录')),
              ]),
            )),
    );
  }

  Widget _section(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...children,
      ]);

  Widget _ri(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(color: AppColors.textPrimary))),
        ]),
      );
}
