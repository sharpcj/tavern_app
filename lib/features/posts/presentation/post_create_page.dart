import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/posts_providers.dart';
import '../data/posts_repository.dart';

/// 发布动态页（对齐 Web PostCreatePage）。
///
/// content 必填；图片多选(仅 JPG/PNG/GIF/WebP，单张≤10MB 客户端预校验)；
/// 分类默认 chat；展示身份默认 real_name。
class PostCreatePage extends ConsumerStatefulWidget {
  const PostCreatePage({super.key});

  @override
  ConsumerState<PostCreatePage> createState() => _PostCreatePageState();
}

class _PostCreatePageState extends ConsumerState<PostCreatePage> {
  final _content = TextEditingController();
  final _picker = ImagePicker();
  final List<XFile> _images = [];

  PostCategory _category = PostCategory.chat;
  DisplayMode _displayMode = DisplayMode.realName;
  bool _submitting = false;

  static const _allowedExt = {'jpg', 'jpeg', 'png', 'gif', 'webp'};
  static const _maxBytes = 10 * 1024 * 1024;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty) return;
      final valid = <XFile>[];
      for (final f in picked) {
        final ext = f.name.split('.').last.toLowerCase();
        if (!_allowedExt.contains(ext)) {
          if (mounted) AppSnackbar.warning(context, '${f.name} 不是支持的图片格式');
          continue;
        }
        final len = await f.length();
        if (len > _maxBytes) {
          if (mounted) AppSnackbar.warning(context, '${f.name} 超过 10 MB');
          continue;
        }
        valid.add(f);
      }
      if (mounted) setState(() => _images.addAll(valid));
    } catch (_) {
      if (mounted) AppSnackbar.error(context, '选择图片失败');
    }
  }

  Future<void> _submit() async {
    if (_content.text.trim().isEmpty) {
      AppSnackbar.warning(context, '请输入内容');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(postsRepositoryProvider).createPost(
            PostCreatePayload(
              content: _content.text.trim(),
              category: _category.value,
              displayMode: _displayMode.value,
              imagePaths: _images.map((e) => e.path).toList(),
            ),
          );
      if (!mounted) return;
      AppSnackbar.success(context, '发布成功');
      context.go(AppRoutes.home);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, asApiException(e).submitMessage('发布失败，请确认图片格式正确且单张不超过 10 MB'));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('发布动态')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('内容', style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              TextField(
                controller: _content,
                maxLines: 6,
                decoration: const InputDecoration(hintText: '分享你的近况、回忆或想法...'),
              ),
              const SizedBox(height: 16),
              const Text('图片（选填）', style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: const Text('选择图片'),
              ),
              const SizedBox(height: 4),
              const Text('可一次选择多张图片，仅支持 JPG、PNG、GIF、WebP，单张不超过 10 MB。',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              if (_images.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _images.length; i++)
                      Chip(
                        label: Text(_images[i].name, overflow: TextOverflow.ellipsis),
                        onDeleted: () => setState(() => _images.removeAt(i)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              const Text('分类', style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              DropdownButtonFormField<PostCategory>(
                initialValue: _category,
                items: PostCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? PostCategory.chat),
              ),
              const SizedBox(height: 16),
              const Text('展示身份', style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              _displayModeSelector(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('发布'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _submitting ? null : () => context.pop(),
                    child: const Text('取消'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _displayModeSelector() {
    return Row(
      children: DisplayMode.values.map((m) {
        return Expanded(
          child: RadioListTile<DisplayMode>(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(m.label, style: const TextStyle(fontSize: 14)),
            value: m,
            // ignore: deprecated_member_use
            groupValue: _displayMode,
            // ignore: deprecated_member_use
            onChanged: (v) => setState(() => _displayMode = v ?? DisplayMode.realName),
          ),
        );
      }).toList(),
    );
  }
}
