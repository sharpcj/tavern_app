import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../application/activities_providers.dart';

/// 发起活动页（对齐 Web ActivityCreatePage，含字段清洗逻辑）。
class ActivityCreatePage extends ConsumerStatefulWidget {
  const ActivityCreatePage({super.key});
  @override
  ConsumerState<ActivityCreatePage> createState() => _ActivityCreatePageState();
}

class _ActivityCreatePageState extends ConsumerState<ActivityCreatePage> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _contactInfo = TextEditingController();

  ActivityType _type = ActivityType.gathering;
  DateTime? _startTime;
  DateTime? _deadline;
  int? _maxParticipants;
  bool _isMultiChoice = false;
  bool _showVoterNames = false;
  bool _allowVoteChange = true;
  final List<TextEditingController> _voteOptions = [TextEditingController(), TextEditingController()];

  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose(); _description.dispose(); _location.dispose(); _contactInfo.dispose();
    for (final c in _voteOptions) c.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context, initialDate: isStart ? (_startTime ?? now) : (_deadline ?? now),
      firstDate: now, lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(picked));
    if (time == null || !mounted) return;
    final dt = DateTime(picked.year, picked.month, picked.day, time.hour, time.minute);
    if (isStart) {
      setState(() => _startTime = dt);
      if (_deadline != null && !_deadline!.isAfter(dt)) setState(() => _deadline = null);
    } else {
      setState(() => _deadline = dt);
    }
  }

  String _fmt(DateTime? dt) => dt == null ? '' : '${dt.month}月${dt.day}日 ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  void _addVoteOption() => setState(() => _voteOptions.add(TextEditingController()));
  void _removeVoteOption(int i) { _voteOptions[i].dispose(); setState(() => _voteOptions.removeAt(i)); }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入标题'); return; }
    if (_description.text.trim().isEmpty) { AppSnackbar.warning(context, '请输入说明'); return; }
    if (_type == ActivityType.gathering) {
      if (_startTime == null) { AppSnackbar.warning(context, '请先选择开始时间'); return; }
      if (_deadline == null) { AppSnackbar.warning(context, '请选择报名截止时间'); return; }
      if (!_deadline!.isAfter(_startTime!)) { AppSnackbar.warning(context, '截止时间必须晚于开始时间'); return; }
    }

    setState(() => _submitting = true);
    try {
      final payload = <String, dynamic>{
        'title': _title.text.trim(),
        'activity_type': _type.value,
        'description': _description.text.trim(),
        if (_location.text.isNotEmpty) 'location': _location.text.trim(),
        if (_contactInfo.text.isNotEmpty) 'contact_info': _contactInfo.text.trim(),
      };
      if (_type == ActivityType.gathering) {
        payload['start_time'] = _startTime!.toUtc().toIso8601String();
        payload['deadline'] = _deadline!.toUtc().toIso8601String();
        if (_maxParticipants != null) payload['max_participants'] = _maxParticipants;
      } else if (_type == ActivityType.voting) {
        payload['is_multi_choice'] = _isMultiChoice;
        payload['show_voter_names'] = _showVoterNames;
        payload['allow_vote_change'] = _allowVoteChange;
        payload['vote_options'] = _voteOptions.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
        if (_deadline != null) payload['deadline'] = _deadline!.toUtc().toIso8601String();
      } else {
        if (_deadline != null) payload['deadline'] = _deadline!.toUtc().toIso8601String();
      }
      await ref.read(activitiesRepositoryProvider).create(payload);
      if (!mounted) return;
      AppSnackbar.success(context, '活动已发布');
      context.go(AppRoutes.activities);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('发布失败'));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('发起活动')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('活动类型', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            SegmentedButton<ActivityType>(
              segments: ActivityType.values.map((t) => ButtonSegment(value: t, label: Text(t.label))).toList(),
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            _f('标题', _title, hint: '活动标题'),
            const SizedBox(height: 12),
            _f('说明', _description, maxLines: 4, hint: '活动详细说明'),
            if (_type == ActivityType.gathering) ...[
              const SizedBox(height: 12),
              _f('地点', _location),
              const SizedBox(height: 12),
              _dtField('开始时间', _startTime, () => _pickDateTime(true), required: true),
              const SizedBox(height: 12),
              _dtField('报名截止时间', _deadline, () => _startTime == null ? null : _pickDateTime(false),
                  hint: _startTime == null ? '请先选择开始时间' : null,
                  validator: () => _deadline == null ? '请选择报名截止时间' : _deadline!.isAfter(_startTime!) ? null : '截止时间必须晚于开始时间'),
              const SizedBox(height: 12),
              Row(children: [
                const Text('人数上限', style: TextStyle(fontWeight: FontWeight.w500)),
                const Spacer(),
                SizedBox(
                  width: 120,
                  child: TextField(
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(() => _maxParticipants = int.tryParse(v)),
                    decoration: const InputDecoration(hintText: '不限'),
                  ),
                ),
              ]),
            ],
            if (_type == ActivityType.voting) ...[
              _sw('允许多选', _isMultiChoice, (v) => _isMultiChoice = v),
              _sw('展示投票参与人', _showVoterNames, (v) => _showVoterNames = v),
              _sw('允许修改投票', _allowVoteChange, (v) => _allowVoteChange = v),
              const SizedBox(height: 8),
              _dtField('截止时间（选填）', _deadline, () => _pickDateTime(false)),
              const SizedBox(height: 12),
              const Text('投票选项', style: TextStyle(fontWeight: FontWeight.w500)),
              ...List.generate(_voteOptions.length, (i) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _voteOptions[i],
                          decoration: InputDecoration(hintText: '选项 ${i + 1}'),
                        ),
                      ),
                      if (_voteOptions.length > 2)
                        IconButton(onPressed: () => _removeVoteOption(i), icon: const Icon(Icons.delete_outline, size: 20)),
                    ]),
                  )),
              TextButton.icon(onPressed: _addVoteOption, icon: const Icon(Icons.add, size: 16), label: const Text('添加选项')),
            ],
            if (_type == ActivityType.chain)
              _dtField('截止时间（选填）', _deadline, () => _pickDateTime(false)),
            const SizedBox(height: 12),
            _f('联系人信息', _contactInfo, hint: '选填'),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('发布活动'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(onPressed: () => context.pop(), child: const Text('取消')),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _f(String label, TextEditingController c, {int maxLines = 1, String? hint}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: c, maxLines: maxLines, decoration: InputDecoration(hintText: hint)),
        ],
      );

  Widget _dtField(String label, DateTime? val, VoidCallback? onTap, {bool required = false, String? hint, String? Function()? validator}) {
    final err = validator?.call();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      const SizedBox(height: 6),
      InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(border: Border.all(color: err != null ? AppColors.danger : AppColors.border), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.calendar_today, size: 16, color: onTap == null ? AppColors.textTertiary : AppColors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(val == null ? (hint ?? '点击选择') : _fmt(val), style: TextStyle(color: val == null ? AppColors.textTertiary : AppColors.textPrimary))),
          ]),
        ),
      ),
      if (err != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(err, style: const TextStyle(color: AppColors.danger, fontSize: 12))),
    ]);
  }

  Widget _sw(String label, bool value, ValueSetter<bool> onChanged) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Switch(value: value, onChanged: (v) => setState(() => onChanged(v))),
        ]),
      );
}
