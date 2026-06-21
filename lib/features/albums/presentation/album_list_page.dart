import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../application/albums_providers.dart';
import '../data/album_models.dart';

/// 相册列表页（对齐 Web AlbumListPage）。
class AlbumListPage extends ConsumerStatefulWidget {
  const AlbumListPage({super.key});
  @override
  ConsumerState<AlbumListPage> createState() => _AlbumListPageState();
}

class _AlbumListPageState extends ConsumerState<AlbumListPage> {
  List<AlbumListItem> _items = [];
  String _category = '';
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  Future<void> _load({int page = 1}) async {
    setState(() { _loading = true; _page = page; _error = null; });
    try {
      final resp = await ref.read(albumsRepositoryProvider).fetchList(category: _category.isEmpty ? null : _category, page: page);
      if (!mounted) return;
      setState(() { _items = resp.results; _total = resp.count; });
    } catch (e) {
      if (mounted) setState(() => _error = asApiException(e).message);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('班级相册'), actions: [
        TextButton.icon(onPressed: () => context.push(AppRoutes.albumCreate), icon: const Icon(Icons.add, size: 18), label: const Text('创建')),
      ]),
      body: SafeArea(child: Column(children: [
        SizedBox(height: 44, child: ListView.separated(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          itemCount: AlbumCategory.values.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final (v, l) = i == 0 ? ('', '全部') : (AlbumCategory.values[i - 1].value, AlbumCategory.values[i - 1].label);
            final sel = v == _category;
            return ChoiceChip(label: Text(l), selected: sel, showCheckmark: false, selectedColor: AppColors.primary.withValues(alpha: 0.12),
              labelStyle: TextStyle(color: sel ? AppColors.primary : AppColors.textSecondary, fontWeight: sel ? FontWeight.w600 : FontWeight.normal),
              onSelected: (_) { _category = v; _load(); });
          },
        )),
        Expanded(child: _loading && _items.isEmpty ? const Center(child: CircularProgressIndicator())
          : (_error != null && _items.isEmpty)
            ? ErrorRetry(message: _error!, icon: Icons.wifi_off_rounded, onRetry: () => _load(page: _page))
          : _items.isEmpty
          ? const Center(child: Text('暂无相册', style: TextStyle(color: AppColors.textSecondary)))
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.72, crossAxisSpacing: 12, mainAxisSpacing: 12),
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final a = _items[i];
                return GestureDetector(
                  onTap: () => context.push(AppRoutes.albumOf(a.id)),
                  child: Container(
                    decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                        child: SizedBox(height: 130, width: double.infinity, child: a.coverUrl != null
                          ? Image.network(a.coverUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _placeholder())
                          : _placeholder())),
                      Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _t(a.categoryDisplay), const SizedBox(height: 4),
                        Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(truncateText(a.description.isNotEmpty ? a.description : '暂无说明', 30), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        Text('${a.photoCount} 张 · ${a.creatorName}', style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                      ])),
                    ]),
                  ),
                );
              },
            )),
        if (_total > 20) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_page > 1) TextButton(onPressed: () => _load(page: _page - 1), child: const Text('上一页')), Text('$_page', style: const TextStyle(color: AppColors.textSecondary)),
          if (_page * 20 < _total) TextButton(onPressed: () => _load(page: _page + 1), child: const Text('下一页')),
        ])),
      ])),
    );
  }

  Widget _placeholder() => Container(color: const Color(0xFFF3F4F6), child: const Center(child: Icon(Icons.photo_outlined, color: AppColors.textTertiary)));
  Widget _t(String t) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: const TextStyle(color: AppColors.info, fontSize: 10, fontWeight: FontWeight.w500)));
}
