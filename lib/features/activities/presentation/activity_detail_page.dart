import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/cache/cache_providers.dart';
import '../../../core/cache/cached_resource.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/report_button.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/activities_providers.dart';
import '../data/activity_models.dart';

/// 活动详情页（对齐 Web ActivityDetailPage，三类型差异化：聚会报名/投票/接龙）。
class ActivityDetailPage extends ConsumerStatefulWidget {
  const ActivityDetailPage({super.key, required this.activityId});
  final int activityId;

  @override
  ConsumerState<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends ConsumerState<ActivityDetailPage> {
  ActivityDetail? _a;
  bool _loading = true;
  bool _submitting = false;

  // Gathering signup
  int _signupCount = 1;
  bool _bringGuests = false;
  final _signupNote = TextEditingController();

  // Voting
  final Set<int> _selectedOptions = {};

  // Chain
  bool _chainWillAttend = true;
  int _chainCount = 1;
  final _chainNote = TextEditingController();

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  // ── 本地缓存（SWR，单实体，无 PII）────
  static const _entityType = 'activity_detail';
  String? get _accountId => ref.read(authProvider).currentUser?.accountId;

  @override
  void initState() {
    super.initState();
    _sub = ref.listenManual(realtimeEventStreamProvider, (prev, next) {
      final ev = next.value;
      if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.activityUpdated && int.tryParse(ev.targetId) == widget.activityId) {
        _load(showLoading: false);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _sub?.close();
    _signupNote.dispose();
    _chainNote.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    final accountId = _accountId;
    // SWR 第一步：先读本地缓存渲染。
    if (accountId != null && accountId.isNotEmpty) {
      try {
        final cached = await ref.read(cacheStoreProvider).readCachedEntity<ActivityDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.activityId.toString(),
              fromJson: ActivityDetail.fromJson,
            );
        if (cached != null && mounted) {
          setState(() { _a = cached; if (showLoading) _loading = false; });
        }
      } catch (_) {/* 缓存读取失败忽略，走网络 */}
    }

    // SWR 第二步：拉网络覆盖并回写缓存。
    try {
      _a = await ref.read(activitiesRepositoryProvider).fetchDetail(widget.activityId);
      if (mounted) setState(() {});
      if (accountId != null && accountId.isNotEmpty && _a != null) {
        unawaited(ref.read(cacheStoreProvider).writeCachedEntity<ActivityDetail>(
              ownerAccountId: accountId,
              entityType: _entityType,
              cacheKey: widget.activityId.toString(),
              entityId: widget.activityId.toString(),
              item: _a!,
              toJson: (i) => i.toJson(),
            ));
      }
    }
    catch (_) {/* 网络失败时保留已渲染的缓存内容 */}
    if (mounted && showLoading) setState(() => _loading = false);
  }

  // Signup
  Future<void> _doSignup() async {
    setState(() => _submitting = true);
    try {
      await ref.read(activitiesRepositoryProvider).signup(
        _a!.id, participantCount: _signupCount, bringGuests: _bringGuests, note: _signupNote.text.trim());
      _signupCount = 1; _bringGuests = false; _signupNote.clear();
      await _load();
      if (mounted) AppSnackbar.success(context, '报名成功');
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('报名失败')); }
    if (mounted) setState(() => _submitting = false);
  }

  // Vote
  Future<void> _doVote() async {
    if (_selectedOptions.isEmpty) { AppSnackbar.warning(context, '请选择选项'); return; }
    setState(() => _submitting = true);
    try {
      await ref.read(activitiesRepositoryProvider).vote(_a!.id, _selectedOptions.toList());
      _selectedOptions.clear();
      await _load();
      if (mounted) AppSnackbar.success(context, '投票成功');
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('投票失败')); }
    if (mounted) setState(() => _submitting = false);
  }

  // Chain
  Future<void> _doChain() async {
    setState(() => _submitting = true);
    try {
      await ref.read(activitiesRepositoryProvider).fillChain(
        _a!.id, willAttend: _chainWillAttend, participantCount: _chainCount, note: _chainNote.text.trim());
      _chainWillAttend = true; _chainCount = 1; _chainNote.clear();
      await _load();
      if (mounted) AppSnackbar.success(context, '填写成功');
    } catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).submitMessage('填写失败')); }
    if (mounted) setState(() => _submitting = false);
  }

  // Dialogs
  void _showSignupSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => StatefulBuilder(builder: (ctx, setSheet) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('我要报名', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            _info('报名使用你的真实姓名，是否带家属由报名人自行选择。'),
            const SizedBox(height: 12),
            const Text('参加人数', style: TextStyle(fontWeight: FontWeight.w500)),
            TextField(keyboardType: TextInputType.number, onChanged: (v) => _signupCount = int.tryParse(v) ?? 1, decoration: const InputDecoration(hintText: '1')),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('带家属'), Switch(value: _bringGuests, onChanged: (v) => setSheet(() => _bringGuests = v)),
            ]),
            TextField(controller: _signupNote, decoration: const InputDecoration(hintText: '备注')),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消'))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: _submitting ? null : () { Navigator.pop(ctx); _doSignup(); }, child: const Text('确认报名'))),
            ]),
          ]),
        );
      }),
    );
  }

  void _showChainSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => StatefulBuilder(builder: (ctx, setSheet) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('填写接龙', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            _info('接龙使用你的真实姓名，填写内容会展示在活动接龙列表中。'),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('是否参加'), Switch(value: _chainWillAttend, onChanged: (v) => setSheet(() => _chainWillAttend = v)),
            ]),
            const Text('人数', style: TextStyle(fontWeight: FontWeight.w500)),
            TextField(keyboardType: TextInputType.number, onChanged: (v) => _chainCount = int.tryParse(v) ?? 1, decoration: const InputDecoration(hintText: '1')),
            TextField(controller: _chainNote, decoration: const InputDecoration(hintText: '备注')),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消'))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(onPressed: _submitting ? null : () { Navigator.pop(ctx); _doChain(); }, child: const Text('确认'))),
            ]),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('活动详情')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _a == null ? const Center(child: Text('活动不存在')) : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _header(),
            const SizedBox(height: 12),
            Text(_a!.description, style: const TextStyle(height: 1.7, color: AppColors.textContent)),
            if (_a!.activityType == 'gathering') ...[
              const SizedBox(height: 12),
              _gatheringInfo(),
              const SizedBox(height: 16),
              _signupList(),
              if (_a!.status == 'open') ...[const SizedBox(height: 12), _actionBtn('我要报名', _showSignupSheet)],
            ],
            if (_a!.activityType == 'voting') ...[
              const SizedBox(height: 12),
              if (_a!.status == 'open') _votingForm(),
              const SizedBox(height: 12),
              Text('投票结果', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ..._a!.voteResults.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${r.text}：${r.count} 票', style: const TextStyle(fontWeight: FontWeight.w500)),
                      if (r.voters != null && r.voters!.isNotEmpty) TextSpan(text: '（${r.voters!.join('、')}）', style: const TextStyle(color: AppColors.textSecondary)),
                    ])),
                  )),
            ],
            if (_a!.activityType == 'chain') ...[
              const SizedBox(height: 12),
              _chainList(),
              if (_a!.status == 'open') ...[const SizedBox(height: 12), _actionBtn('填写接龙', _showChainSheet)],
            ],
            const SizedBox(height: 20),
            OutlinedButton(onPressed: () => context.pop(), child: const Text('返回列表')),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }

  Widget _header() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _t(_a!.activityTypeDisplay, _a!.activityType == 'gathering' ? AppColors.success : _a!.activityType == 'voting' ? AppColors.warning : AppColors.info),
          const SizedBox(width: 8),
          _t(_a!.statusDisplay, _a!.status == 'open' ? AppColors.success : _a!.status == 'closed' ? AppColors.info : _a!.status == 'cancelled' ? AppColors.danger : AppColors.textSecondary),
        ]),
        const SizedBox(height: 8),
        Text(_a!.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('发起人：${_a!.initiatorName} · ${TimeFormat.short(_a!.createdAt)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(height: 4),
        ReportButton(targetType: ReportTargetType.activity, objectId: _a!.id),
      ]);

  Widget _gatheringInfo() => Column(children: [
        _ri('地点', _a!.location.isEmpty ? '-' : _a!.location),
        _ri('时间', _a!.startTime != null ? TimeFormat.short(_a!.startTime) : '-'),
        _ri('截止', _a!.deadline != null ? TimeFormat.short(_a!.deadline) : '-'),
        _ri('人数上限', _a!.maxParticipants?.toString() ?? '不限'),
      ]);

  Widget _signupList() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('报名名单 (${_a!.signups.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        if (_a!.signups.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('暂无报名', style: TextStyle(color: AppColors.textSecondary))),
        ..._a!.signups.map((s) => _recordCard(s.realName, '${s.participantCount} 人', '带家属：${s.bringGuests ? "是" : "否"}', '备注：${s.note.isEmpty ? "无" : s.note}')),
      ]);

  Widget _votingForm() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_a!.isMultiChoice ? '投票（可多选）' : '投票（单选）', style: const TextStyle(fontWeight: FontWeight.w600)),
        ..._a!.voteOptions.map((o) => CheckboxListTile(
              value: _selectedOptions.contains(o.id),
              onChanged: (checked) => setState(() {
                if (checked == true) {
                  if (_a!.isMultiChoice) { _selectedOptions.add(o.id); } else { _selectedOptions..clear()..add(o.id); }
                } else { _selectedOptions.remove(o.id); }
              }),
              title: Text(o.text), dense: true, controlAffinity: ListTileControlAffinity.leading,
            )),
        _actionBtn('提交投票', _doVote),
      ]);

  Widget _chainList() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('接龙列表', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        if (_a!.chainRecords.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('暂无接龙', style: TextStyle(color: AppColors.textSecondary))),
        ..._a!.chainRecords.map((r) => _recordCard(r.realName, r.willAttend ? '参加' : '不参加', '人数：${r.participantCount} 人', '备注：${r.note.isEmpty ? "无" : r.note}')),
      ]);

  Widget _recordCard(String title, String subtitle, String detail, String note) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.cardBackground, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), const SizedBox(width: 8), Text(subtitle, style: const TextStyle(color: AppColors.textSecondary))]),
          Text(detail, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(note, style: const TextStyle(fontSize: 13, color: AppColors.textContent)),
        ]),
      );

  Widget _ri(String label, String value) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
        SizedBox(width: 72, child: Text(label, style: const TextStyle(color: AppColors.textSecondary))),
        Expanded(child: Text(value, style: const TextStyle(color: AppColors.textPrimary))),
      ]));

  Widget _t(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)));

  Widget _actionBtn(String text, VoidCallback onPressed) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: _submitting ? null : onPressed,
              child: _submitting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(text)),
        ));

  Widget _info(String text) => Container(
        padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
        child: Row(children: [const Icon(Icons.info_outline, size: 16, color: AppColors.primary), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textContent)))]));
}
