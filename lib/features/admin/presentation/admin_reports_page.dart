import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

/// 举报处理页（对齐 Web AdminReportsPage）。
class AdminReportsPage extends ConsumerStatefulWidget {
  const AdminReportsPage({super.key});
  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage> {
  List<ReportItem> _items = [];
  String _filter = 'pending';
  bool _loading = false;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { final r = await ref.read(adminRepositoryProvider).fetchReports(status: _filter.isEmpty ? null : _filter); if (mounted) setState(() => _items = r.results); }
    catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _handle(ReportItem rpt) {
    String action = 'ignore';
    final reason = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (c, s) => AlertDialog(
        title: const Text('处理举报'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('举报对象：${rpt.targetType} #${rpt.objectId}', style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('内容摘要：${rpt.targetLabel}', style: const TextStyle(color: AppColors.textSecondary)),
          Text('举报说明：${rpt.description.isEmpty ? "无" : rpt.description}', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(initialValue: action, items: const [DropdownMenuItem(value: 'ignore', child: Text('忽略举报')), DropdownMenuItem(value: 'hide_content', child: Text('隐藏内容')), DropdownMenuItem(value: 'delete_content', child: Text('删除内容')), DropdownMenuItem(value: 'request_revision', child: Text('要求修改')), DropdownMenuItem(value: 'warn_user', child: Text('警告用户')), DropdownMenuItem(value: 'restrict_user', child: Text('限制用户')), DropdownMenuItem(value: 'ban_user', child: Text('封禁用户'))], onChanged: (v) => v != null ? s(() => action = v) : null, decoration: const InputDecoration(labelText: '处理动作')),
          const SizedBox(height: 10),
          TextField(controller: reason, maxLines: 3, decoration: const InputDecoration(labelText: '处理说明')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ElevatedButton(onPressed: () async {
            await ref.read(adminRepositoryProvider).handleReport(rpt.id, action, reason: reason.text);
            if (mounted) { Navigator.pop(ctx); AppSnackbar.success(context, '举报已处理'); _load(); }
          }, child: const Text('确认处理')),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.all(16), child: Text('举报处理', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
    SizedBox(height: 44, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), itemCount: 4, separatorBuilder: (_, __) => const SizedBox(width: 6), itemBuilder: (_, i) {
      final (v, l) = [('', '全部'), ('pending', '待处理'), ('resolved', '已处理'), ('ignored', '已忽略')][i];
      return ChoiceChip(label: Text(l), selected: v == _filter, showCheckmark: false, selectedColor: AppColors.primary.withValues(alpha: 0.12), labelStyle: TextStyle(color: v == _filter ? AppColors.primary : AppColors.textSecondary, fontWeight: v == _filter ? FontWeight.w600 : FontWeight.normal), onSelected: (_) { _filter = v; _load(); });
    })),
    if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
    ..._items.map((r) => Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('#${r.id} ${r.reporterName}', style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), _t(r.statusDisplay, r.status == 'resolved' ? AppColors.success : r.status == 'ignored' ? AppColors.info : AppColors.warning)]),
        Text('${r.targetType} - ${r.targetLabel}', style: const TextStyle(color: AppColors.textSecondary)),
        Text(r.reasonDisplay, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Align(alignment: Alignment.centerRight, child: TextButton(onPressed: r.status == 'resolved' || r.status == 'ignored' ? null : () => _handle(r), child: const Text('处理', style: TextStyle(fontSize: 13)))),
      ]),
    )),
  ]));

  Widget _t(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w500)));
}
