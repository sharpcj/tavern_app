import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/announcements_providers.dart';

/// 发布公告页（对齐 Web AnnouncementCreatePage，仅 moderator+）。
class AnnouncementCreatePage extends ConsumerStatefulWidget {
  const AnnouncementCreatePage({super.key});
  @override
  ConsumerState<AnnouncementCreatePage> createState() => _AnnouncementCreatePageState();
}

class _AnnouncementCreatePageState extends ConsumerState<AnnouncementCreatePage> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  String _status = 'published';
  bool _isPinned = false;
  bool _requireReadConfirm = false;
  DateTime? _expiresAt;
  bool _submitting = false;

  @override
  void dispose() { _title.dispose(); _content.dispose(); super.dispose(); }

  Future<void> _pickExpiry() async {
    final picked = await showDatePicker(
      context: context, initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null && mounted) setState(() => _expiresAt = picked);
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入标题'); return; }
    if (_content.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入内容'); return; }
    setState(() => _submitting = true);
    try {
      final created = await ref.read(announcementsRepositoryProvider).create({
        'title': _title.text.trim(),
        'content': _content.text.trim(),
        'is_pinned': _isPinned,
        'require_read_confirm': _requireReadConfirm,
        'status': _status,
        'expires_at': _expiresAt?.toUtc().toIso8601String(),
      });
      if (!mounted) return;
      AppSnackbar.success(context, '公告已发布');
      context.go(AppRoutes.announcementOf(created.id));
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('发布失败')); }
    if (mounted) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('发布公告')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('公告仅管理员和管理会员可发布，用于班级重要事项。', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            _f('标题', _title),
            const SizedBox(height: 12),
            _f('内容', _content, maxLines: 6),
            const SizedBox(height: 14),
            Row(children: [
              const Text('状态', style: TextStyle(fontWeight: FontWeight.w500)),
              const Spacer(),
              SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'published', label: Text('发布')), ButtonSegment(value: 'hidden', label: Text('隐藏'))],
                selected: {_status},
                onSelectionChanged: (s) => setState(() => _status = s.first),
              ),
            ]),
            _sw('置顶', _isPinned, (v) => _isPinned = v),
            _sw('需要已读确认', _requireReadConfirm, (v) => _requireReadConfirm = v),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickExpiry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.calendar_today, size: 16, color: AppColors.primary), const SizedBox(width: 8),
                  Expanded(child: Text(_expiresAt == null ? '有效期至（选填）' : '${_expiresAt!.year}/${_expiresAt!.month}/${_expiresAt!.day}',
                      style: TextStyle(color: _expiresAt == null ? AppColors.textTertiary : AppColors.textPrimary))),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('发布公告'),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _f(String label, TextEditingController c, {int maxLines = 1}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)), const SizedBox(height: 6), TextField(controller: c, maxLines: maxLines)]);

  Widget _sw(String label, bool v, ValueSetter<bool> cb) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label), Switch(value: v, onChanged: (b) => setState(() => cb(b)))],
        ));
}
