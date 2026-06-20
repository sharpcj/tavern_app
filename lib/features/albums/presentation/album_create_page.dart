import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/albums_providers.dart';

/// 创建相册页（对齐 Web AlbumCreatePage）。
class AlbumCreatePage extends ConsumerStatefulWidget {
  const AlbumCreatePage({super.key});
  @override
  ConsumerState<AlbumCreatePage> createState() => _AlbumCreatePageState();
}

class _AlbumCreatePageState extends ConsumerState<AlbumCreatePage> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  AlbumCategory _category = AlbumCategory.memory;
  int? _activityId;
  bool _submitting = false;

  @override
  void dispose() { _title.dispose(); _desc.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入标题'); return; }
    setState(() => _submitting = true);
    try {
      final album = await ref.read(albumsRepositoryProvider).createAlbum(
        _title.text.trim(), _desc.text.trim(), _category.value, activity: _activityId);
      if (!mounted) return;
      AppSnackbar.success(context, '相册已创建');
      context.go(AppRoutes.albumOf(album.id));
    } catch (_) { if (mounted) AppSnackbar.error(context, '创建失败'); }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('创建相册')),
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('相册内容仅对审核通过的同学开放。上传涉及他人的照片前，请尊重当事人的感受。', style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        _f('标题', _title), const SizedBox(height: 12),
        const Text('分类', style: TextStyle(fontWeight: FontWeight.w500)), const SizedBox(height: 6),
        DropdownButtonFormField<AlbumCategory>(initialValue: _category, items: AlbumCategory.values.map((c) => DropdownMenuItem(value: c, child: Text(c.label))).toList(), onChanged: (v) => setState(() => _category = v ?? AlbumCategory.memory)),
        const SizedBox(height: 12),
        _f('说明', _desc, maxLines: 4),
        const SizedBox(height: 12),
        Row(children: [const Text('关联活动 ID（选填）', style: TextStyle(fontWeight: FontWeight.w500)), const Spacer(), SizedBox(width: 120, child: TextField(keyboardType: TextInputType.number, onChanged: (v) => _activityId = int.tryParse(v)))]),
        const SizedBox(height: 24),
        Row(children: [Expanded(child: ElevatedButton(onPressed: _submitting ? null : _submit, child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('创建'))), const SizedBox(width: 12), OutlinedButton(onPressed: () => context.pop(), child: const Text('取消'))]),
      ]))),
    );
  }

  Widget _f(String l, TextEditingController c, {int maxLines = 1}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(fontWeight: FontWeight.w500)), const SizedBox(height: 6), TextField(controller: c, maxLines: maxLines)]);
}
