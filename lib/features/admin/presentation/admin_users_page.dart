import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});
  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  List<AdminUser> _users = [];
  String _status = '', _role = '';
  bool _loading = false;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { final r = await ref.read(adminRepositoryProvider).fetchUsers(status: _status.isEmpty ? null : _status, role: _role.isEmpty ? null : _role); if (mounted) setState(() => _users = r.results); }
    catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _edit(AdminUser u) {
    String role = u.role;
    String status = u.accountStatus;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, s) => AlertDialog(
        title: const Text('编辑用户'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(initialValue: role, items: const [DropdownMenuItem(value: 'classmate', child: Text('普通同学')), DropdownMenuItem(value: 'moderator', child: Text('管理会员')), DropdownMenuItem(value: 'super_admin', child: Text('超级管理员'))], onChanged: (v) => v != null ? s(() => role = v) : null, decoration: const InputDecoration(labelText: '角色')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: status, items: const [DropdownMenuItem(value: 'normal', child: Text('正常')), DropdownMenuItem(value: 'restricted', child: Text('已限制')), DropdownMenuItem(value: 'banned', child: Text('已封禁'))], onChanged: (v) => v != null ? s(() => status = v) : null, decoration: const InputDecoration(labelText: '状态')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(onPressed: () async {
            await ref.read(adminRepositoryProvider).updateUser(u.accountId, role: role, accountStatus: status);
            if (mounted) { Navigator.pop(ctx); AppSnackbar.success(context, '已保存'); _load(); }
          }, child: const Text('保存')),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
        const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 4), child: Align(alignment: Alignment.centerLeft, child: Text('用户管理', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)))),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(children: [
            Expanded(child: DropdownButtonFormField<String>(initialValue: _status.isEmpty ? null : _status, items: const [DropdownMenuItem(value: '', child: Text('全部状态')), DropdownMenuItem(value: 'normal', child: Text('正常')), DropdownMenuItem(value: 'restricted', child: Text('已限制')), DropdownMenuItem(value: 'banned', child: Text('已封禁'))], onChanged: (v) { _status = v ?? ''; _load(); }, decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)))),
            const SizedBox(width: 8),
            Expanded(child: DropdownButtonFormField<String>(initialValue: _role.isEmpty ? null : _role, items: const [DropdownMenuItem(value: '', child: Text('全部角色')), DropdownMenuItem(value: 'classmate', child: Text('普通同学')), DropdownMenuItem(value: 'moderator', child: Text('管理会员')), DropdownMenuItem(value: 'super_admin', child: Text('超级管理员'))], onChanged: (v) { _role = v ?? ''; _load(); }, decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)))),
          ]),
        ),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              itemCount: _users.length,
              itemBuilder: (_, i) => _card(_users[i]),
            ),
          ),
      ]);
  }

  Widget _card(AdminUser u) => Container(
    margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(u.realName, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), _t(u.roleDisplay, AppColors.primary), const SizedBox(width: 6), _t(u.accountStatusDisplay, u.accountStatus == 'normal' ? AppColors.success : u.accountStatus == 'banned' ? AppColors.danger : AppColors.warning)]),
      const SizedBox(height: 4),
      Text(u.email, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      Row(children: [Expanded(child: Text('审核: ${u.reviewStatusDisplay}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), TextButton(style: _dense(), onPressed: () => _edit(u), child: const Text('编辑', style: TextStyle(fontSize: 13)))]),
    ]),
  );

  Widget _t(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)));
  ButtonStyle _dense() => TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
}
