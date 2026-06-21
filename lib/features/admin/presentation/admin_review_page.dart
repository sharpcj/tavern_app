import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

class AdminReviewPage extends ConsumerStatefulWidget {
  const AdminReviewPage({super.key});
  @override
  ConsumerState<AdminReviewPage> createState() => _AdminReviewPageState();
}

class _AdminReviewPageState extends ConsumerState<AdminReviewPage> {
  List<AdminUser> _items = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { _items = await ref.read(adminRepositoryProvider).fetchPendingReviews(); }
    catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _review(String accountId, String action) async {
    try { await ref.read(adminRepositoryProvider).reviewUser(accountId, action); await _load(); if (mounted) AppSnackbar.success(context, '审核完成'); }
    catch (_) { if (mounted) AppSnackbar.error(context, '操作失败'); }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.all(16), child: Text('用户审核', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
    if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
    ..._items.map((u) => Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(u.realName, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), _t(u.reviewStatusDisplay, u.reviewStatus == 'approved' ? AppColors.success : u.reviewStatus == 'rejected' ? AppColors.danger : AppColors.warning)]),
        Text(u.email, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text('${u.highSchool} · ${u.highSchoolClass}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        if (u.extraInfo.isNotEmpty) Text(u.extraInfo, style: const TextStyle(color: AppColors.textContent, fontSize: 13)),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => _review(u.accountId, 'approve'), child: const Text('通过', style: TextStyle(color: AppColors.success))),
          TextButton(onPressed: () => _review(u.accountId, 'reject'), child: const Text('拒绝', style: TextStyle(color: AppColors.danger))),
          TextButton(onPressed: () => _review(u.accountId, 'need_more_info'), child: const Text('补充资料', style: TextStyle(color: AppColors.warning))),
        ]),
      ]),
    )),
  ]));

  Widget _t(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)));
}
