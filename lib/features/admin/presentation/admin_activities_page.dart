import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

class AdminActivitiesPage extends ConsumerStatefulWidget {
  const AdminActivitiesPage({super.key});
  @override
  ConsumerState<AdminActivitiesPage> createState() => _AdminActivitiesPageState();
}

class _AdminActivitiesPageState extends ConsumerState<AdminActivitiesPage> {
  List<AdminActivityItem> _items = [];
  Map<int, String> _statusMap = {};
  String _filter = '';
  bool _loading = false;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ref.read(adminRepositoryProvider).fetchActivities(status: _filter.isEmpty ? null : _filter);
      if (!mounted) return;
      setState(() { _items = r.results; _statusMap = {for (final i in r.results) i.id: i.status}; });
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _changeStatus(int id, String status) async {
    try { await ref.read(adminRepositoryProvider).updateActivityStatus(id, status); setState(() => _statusMap[id] = status); AppSnackbar.success(context, '状态已更新'); }
    catch (_) { AppSnackbar.error(context, '操作失败'); }
  }

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('确认'), content: const Text('确定删除此活动？'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定'))])) ?? false;
    if (!ok) return;
    try { await ref.read(adminRepositoryProvider).deleteActivity(id, '管理员删除'); await _load(); AppSnackbar.success(context, '已删除'); }
    catch (_) { AppSnackbar.error(context, '操作失败'); }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.all(16), child: Text('活动管理', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: DropdownButtonFormField<String>(initialValue: _filter.isEmpty ? null : _filter, items: const [DropdownMenuItem(value: '', child: Text('全部状态')), DropdownMenuItem(value: 'preparing', child: Text('筹备中')), DropdownMenuItem(value: 'open', child: Text('报名中')), DropdownMenuItem(value: 'closed', child: Text('已截止')), DropdownMenuItem(value: 'finished', child: Text('已结束')), DropdownMenuItem(value: 'cancelled', child: Text('已取消'))], onChanged: (v) { _filter = v ?? ''; _load(); }, decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)))),
    if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
    ..._items.map((a) => Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${a.initiatorName} · #${a.id}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))])),
        const SizedBox(width: 8),
        SizedBox(width: 100, child: DropdownButtonFormField<String>(
          initialValue: _statusMap[a.id],
          items: const [DropdownMenuItem(value: 'preparing', child: Text('筹备中')), DropdownMenuItem(value: 'open', child: Text('报名中')), DropdownMenuItem(value: 'closed', child: Text('已截止')), DropdownMenuItem(value: 'finished', child: Text('已结束')), DropdownMenuItem(value: 'cancelled', child: Text('已取消'))],
          onChanged: (v) { if (v != null) _changeStatus(a.id, v); },
          decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          isExpanded: false,
        )),
        TextButton(style: _d(AppColors.danger), onPressed: () => _delete(a.id), child: const Text('删除', style: TextStyle(fontSize: 13))),
      ]),
    )),
  ]));

  ButtonStyle _d(Color c) => TextButton.styleFrom(foregroundColor: c, padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
}
