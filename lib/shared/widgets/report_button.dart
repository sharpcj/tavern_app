import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/theme/app_theme.dart';
import '../enums/app_enums.dart';
import '../../features/reports/application/reports_providers.dart';
import 'app_snackbar.dart';

/// 可复用举报按钮（对齐 Web ReportButton）。
///
/// 点击弹出底部弹窗，选举报理由 + 选填补充说明，提交后提示成功。
/// 出现在动态、评论、照片、照片评论、活动、生日祝福的操作区。
class ReportButton extends ConsumerWidget {
  const ReportButton({super.key, required this.targetType, required this.objectId});

  final ReportTargetType targetType;
  final int objectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.warning,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: () => _openSheet(context, ref),
      child: const Text('举报', style: TextStyle(fontSize: 13)),
    );
  }

  void _openSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => _ReportSheet(
        targetType: targetType,
        objectId: objectId,
        ref: ref,
      ),
    );
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.targetType, required this.objectId, required this.ref});
  final ReportTargetType targetType;
  final int objectId;
  final WidgetRef ref;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ReportReason _reason = ReportReason.other;
  final _description = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await widget.ref.read(reportsRepositoryProvider).createReport(
            targetType: widget.targetType,
            objectId: widget.objectId,
            reason: _reason,
            description: _description.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      AppSnackbar.success(context, '举报已提交，管理员会尽快处理');
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, asApiException(e).submitMessage('举报提交失败，请稍后再试'));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('举报内容',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          const Text('举报理由', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          DropdownButtonFormField<ReportReason>(
            initialValue: _reason,
            items: ReportReason.values
                .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                .toList(),
            onChanged: (v) => setState(() => _reason = v ?? ReportReason.other),
          ),
          const SizedBox(height: 14),
          const Text('补充说明', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          TextField(
            controller: _description,
            maxLines: 3,
            decoration: const InputDecoration(hintText: '可选，说明具体情况'),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('提交举报'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
