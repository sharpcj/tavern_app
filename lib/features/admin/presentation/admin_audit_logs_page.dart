import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/utils/formatters.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

/// 操作日志页（对齐 Web AdminAuditLogsPage）。
class AdminAuditLogsPage extends ConsumerStatefulWidget {
  const AdminAuditLogsPage({super.key});
  @override
  ConsumerState<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends ConsumerState<AdminAuditLogsPage> {
  List<AuditLogItem> _items = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { _items = await ref.read(adminRepositoryProvider).fetchAuditLogs(); }
    catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.all(16), child: Text('操作日志', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
    if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
    ..._items.map((l) => Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('#${l.id} ${l.actorName}', style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), Text(TimeFormat.full(l.createdAt), style: const TextStyle(color: AppColors.textTertiary, fontSize: 11))]),
        Text('动作: ${l.action}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        if (l.targetType != null) Text('对象: ${l.targetType} #${l.targetObjectId}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        if (l.reason.isNotEmpty) Text('原因: ${l.reason}', style: const TextStyle(fontSize: 13)),
      ]),
    )),
  ]));
}
