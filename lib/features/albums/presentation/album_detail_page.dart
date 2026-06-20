import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/albums_providers.dart';
import '../data/album_models.dart';

/// 相册详情页（对齐 Web AlbumDetailPage，含上传照片弹窗）。
class AlbumDetailPage extends ConsumerStatefulWidget {
  const AlbumDetailPage({super.key, required this.albumId});
  final int albumId;
  @override
  ConsumerState<AlbumDetailPage> createState() => _AlbumDetailPageState();
}

class _AlbumDetailPageState extends ConsumerState<AlbumDetailPage> {
  AlbumDetail? _a;
  bool _loading = true;
  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  @override
  void initState() { super.initState(); _sub = ref.listenManual(realtimeEventStreamProvider, (p, n) {
    final ev = n.value; if (ev == null) return;
    if (ev.typeEnum == RealtimeEventType.albumPhotoCreated && ev.payload['album_id'] == widget.albumId) _load(showLoading: false);
  });
  WidgetsBinding.instance.addPostFrameCallback((_) => _load()); }

  @override
  void dispose() { _sub?.close(); super.dispose(); }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    try { _a = await ref.read(albumsRepositoryProvider).fetchDetail(widget.albumId); }
    catch (_) {}
    if (mounted && showLoading) setState(() => _loading = false);
  }

  void _showUpload() {
    String? _imgPath;
    final _cap = TextEditingController();
    DisplayMode _mode = DisplayMode.realName;
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => StatefulBuilder(builder: (ctx, s) => Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('上传照片', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (p == null) return;
                  final ext = p.name.split('.').last.toLowerCase();
                  if (!{'jpg', 'jpeg', 'png', 'gif', 'webp'}.contains(ext)) { AppSnackbar.warning(ctx, '只能上传 JPG、PNG、GIF 或 WebP 图片'); return; }
                  s(() => _imgPath = p.path);
                },
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18), label: const Text('选择图片')),
              if (_imgPath != null) Text('已选择：${_imgPath!.split('/').last}', style: const TextStyle(color: AppColors.primary)),
              const SizedBox(height: 10), const Text('说明'), TextField(controller: _cap, maxLines: 3, decoration: const InputDecoration(hintText: '选填')),
              const SizedBox(height: 8),
              Row(children: DisplayMode.values.map((m) => Expanded(child: RadioListTile<DisplayMode>(title: Text(m.label, style: const TextStyle(fontSize: 13)), value: m, groupValue: _mode, onChanged: (v) => s(() => _mode = v ?? DisplayMode.realName), dense: true, contentPadding: EdgeInsets.zero))).toList()),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消'))),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(onPressed: _imgPath == null ? null : () async {
                  Navigator.pop(ctx);
                  await ref.read(albumsRepositoryProvider).uploadPhoto(widget.albumId, _imgPath!, _cap.text.trim(), _mode.value);
                  if (mounted) { AppSnackbar.success(context, '照片已上传'); _load(); }
                }, child: const Text('上传'))),
              ]),
            ]))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('相册详情')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _a == null ? const Center(child: Text('相册不存在')) : SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _t(_a!.categoryDisplay), const Spacer(),
            ElevatedButton.icon(onPressed: _showUpload, icon: const Icon(Icons.upload, size: 16), label: const Text('上传照片')),
          ]),
          const SizedBox(height: 8),
          Text(_a!.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Text('创建人：${_a!.creatorName} · ${_a!.photoCount} 张照片', style: const TextStyle(color: AppColors.textSecondary)),
          if (_a!.description.isNotEmpty) ...[const SizedBox(height: 10), Text(_a!.description, style: const TextStyle(height: 1.7, color: AppColors.textContent))],
          const SizedBox(height: 16),
          if (_a!.photos.isEmpty) const Text('这个相册还没有照片', style: TextStyle(color: AppColors.textSecondary)),
          ..._a!.photos.map((p) => GestureDetector(
                onTap: () => context.push(AppRoutes.photoOf(p.id)),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(10)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                      child: Image.network(p.imageUrl, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 180, child: Center(child: Icon(Icons.broken_image_outlined))))),
                    Padding(padding: const EdgeInsets.all(10), child: Text(p.caption.isNotEmpty ? p.caption : '暂无说明', style: TextStyle(color: p.caption.isNotEmpty ? AppColors.textContent : AppColors.textSecondary))),
                  ]),
                ),
              )),
        ])),
      ),
    );
  }

  Widget _t(String t) => Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(t, style: const TextStyle(color: AppColors.info, fontSize: 11, fontWeight: FontWeight.w500)));
}
