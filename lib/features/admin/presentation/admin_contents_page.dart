import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/admin_providers.dart';
import '../data/admin_models.dart';

/// 内容管理页（对齐 Web AdminContentsPage）：4 tab（动态/评论/照片/相册），隐藏+删除。
class AdminContentsPage extends ConsumerStatefulWidget {
  const AdminContentsPage({super.key});
  @override
  ConsumerState<AdminContentsPage> createState() => _AdminContentsPageState();
}

class _AdminContentsPageState extends ConsumerState<AdminContentsPage> {
  String _tab = 'posts';
  List<AdminContentItem> _items = [];
  bool _loading = false;

  final _tabs = const [('posts', '动态'), ('comments', '评论'), ('photos', '照片'), ('albums', '相册')];

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try { final r = await ref.read(adminRepositoryProvider).fetchContents(_tab); if (mounted) setState(() => _items = r.results); }
    catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _hide(int id) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('确认'), content: const Text('确定隐藏？'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定'))])) ?? false;
    if (!ok) return;
    try { await ref.read(adminRepositoryProvider).hideContent(_tab, id); await _load(); if (mounted) AppSnackbar.success(context, '已隐藏'); }
    catch (_) { if (mounted) AppSnackbar.error(context, '操作失败'); }
  }

  Future<void> _delete(int id) async {
    if (_tab == 'photos' || _tab == 'albums') return;
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('确认'), content: const Text('确定删除？此操作不可撤销。'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定', style: TextStyle(color: AppColors.danger)))])) ?? false;
    if (!ok) return;
    try { await ref.read(adminRepositoryProvider).deleteContent(_tab, id); await _load(); if (mounted) AppSnackbar.success(context, '已删除'); }
    catch (_) { if (mounted) AppSnackbar.error(context, '操作失败'); }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Padding(padding: EdgeInsets.only(left: 16, top: 16), child: Text('内容管理', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
    SizedBox(height: 44, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), itemCount: 4, separatorBuilder: (_, __) => const SizedBox(width: 6), itemBuilder: (_, i) { final (v, l) = _tabs[i]; return ChoiceChip(label: Text(l), selected: v == _tab, showCheckmark: false, selectedColor: AppColors.primary.withValues(alpha: 0.12), labelStyle: TextStyle(color: v == _tab ? AppColors.primary : AppColors.textSecondary, fontWeight: v == _tab ? FontWeight.w600 : FontWeight.normal), onSelected: (_) { _tab = v; _load(); }); })),
    if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
    ..._items.map((c) => Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Text('#${c.id}', style: const TextStyle(fontWeight: FontWeight.w600)), const SizedBox(width: 8), Text(c.nameDisplay, style: const TextStyle(color: AppColors.textSecondary))]),
      Text(c.contentDisplay, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.5)),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        TextButton(style: _d(AppColors.warning), onPressed: () => _hide(c.id), child: const Text('隐藏', style: TextStyle(fontSize: 13))),
        if (_tab == 'posts' || _tab == 'comments') TextButton(style: _d(AppColors.danger), onPressed: () => _delete(c.id), child: const Text('删除', style: TextStyle(fontSize: 13))),
      ]),
    ]))),
  ]));

  ButtonStyle _d(Color c) => TextButton.styleFrom(foregroundColor: c, padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
}
