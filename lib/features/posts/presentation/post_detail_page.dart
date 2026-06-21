import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/enums/app_enums.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/report_button.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/posts_providers.dart';
import '../data/post_models.dart';
import '../data/posts_repository.dart';

/// 动态详情页（对齐 Web PostDetailPage）：含编辑/删除 + 两级扁平评论回复 + 实时订阅。
class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({super.key, required this.postId});
  final int postId;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  PostDetail? _post;
  List<CommentItem> _comments = [];
  bool _loading = true;

  // 评论/回复共用展示身份。
  DisplayMode _commentMode = DisplayMode.realName;
  final _newComment = TextEditingController();
  bool _postingComment = false;

  // 回复状态：当前正在回复的评论/回复 id 与目标名。
  int? _replyingTo;
  String _replyTargetName = '';
  final _replyContent = TextEditingController();
  bool _postingReply = false;

  // 编辑动态。
  bool _editing = false;
  final _editContent = TextEditingController();
  bool _saving = false;

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _sub = ref.listenManual(realtimeEventStreamProvider, (prev, next) {
      final ev = next.value;
      if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.postUpdated &&
          int.tryParse(ev.targetId) == widget.postId) {
        _load(showLoading: false);
      }
      if (ev.typeEnum == RealtimeEventType.commentCreated &&
          ev.payload['post_id'] == widget.postId) {
        _load(showLoading: false);
      }
    });
  }

  @override
  void dispose() {
    _sub?.close();
    _newComment.dispose();
    _replyContent.dispose();
    _editContent.dispose();
    super.dispose();
  }

  String? get _myAccountId => ref.read(authProvider).currentUser?.accountId;
  bool get _isAuthor => _post != null && _post!.authorId == _myAccountId;

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      final repo = ref.read(postsRepositoryProvider);
      final post = await repo.fetchDetail(widget.postId);
      final comments = await repo.fetchComments(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = post;
        _comments = comments;
      });
    } catch (_) {
    } finally {
      if (mounted && showLoading) setState(() => _loading = false);
    }
  }

  Future<void> _submitComment() async {
    if (_newComment.text.trim().isEmpty) return;
    setState(() => _postingComment = true);
    try {
      await ref.read(postsRepositoryProvider).createComment(
            widget.postId,
            CommentCreatePayload(content: _newComment.text.trim(), displayMode: _commentMode.value),
          );
      _newComment.clear();
      await _reloadComments();
    } catch (e) {
      if (mounted) AppSnackbar.error(context, asApiException(e).message);
    } finally {
      if (mounted) setState(() => _postingComment = false);
    }
  }

  void _startReply(int commentId, String targetName) {
    setState(() {
      _replyingTo = commentId;
      _replyTargetName = targetName;
      _replyContent.clear();
    });
  }

  void _cancelReply() {
    setState(() {
      _replyingTo = null;
      _replyTargetName = '';
      _replyContent.clear();
    });
  }

  Future<void> _submitReply(int commentId) async {
    if (_replyContent.text.trim().isEmpty) return;
    setState(() => _postingReply = true);
    try {
      await ref.read(postsRepositoryProvider).replyToComment(
            commentId,
            CommentCreatePayload(content: _replyContent.text.trim(), displayMode: _commentMode.value),
          );
      _cancelReply();
      await _reloadComments();
    } catch (e) {
      if (mounted) AppSnackbar.error(context, asApiException(e).message);
    } finally {
      if (mounted) setState(() => _postingReply = false);
    }
  }

  Future<void> _reloadComments() async {
    final comments = await ref.read(postsRepositoryProvider).fetchComments(widget.postId);
    if (mounted) setState(() => _comments = comments);
  }

  Future<void> _deleteComment(int commentId) async {
    final ok = await _confirm('确定删除这条评论？');
    if (!ok) return;
    try {
      await ref.read(postsRepositoryProvider).deleteComment(commentId);
      await _reloadComments();
      if (mounted) AppSnackbar.success(context, '已删除');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, asApiException(e).message);
    }
  }

  void _startEdit() {
    setState(() {
      _editContent.text = _post!.content;
      _editing = true;
    });
  }

  Future<void> _saveEdit() async {
    setState(() => _saving = true);
    try {
      final updated = await ref.read(postsRepositoryProvider)
          .updatePostContent(widget.postId, _editContent.text.trim());
      if (!mounted) return;
      setState(() {
        _post = updated;
        _editing = false;
      });
      AppSnackbar.success(context, '已保存');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, '保存失败');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deletePost() async {
    final ok = await _confirm('确定删除这条动态？');
    if (!ok) return;
    try {
      await ref.read(postsRepositoryProvider).deletePost(widget.postId);
      if (!mounted) return;
      AppSnackbar.success(context, '已删除');
      context.go(AppRoutes.home);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, asApiException(e).message);
    }
  }

  Future<bool> _confirm(String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('确认'),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('确定', style: TextStyle(color: AppColors.danger)),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('动态详情')),
      body: SafeArea(
        child: _loading
            ? const LoadingIndicator()
            : _post == null
                ? const EmptyState(message: '动态不存在或已被删除')
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _postHeader(),
                      const SizedBox(height: 12),
                      if (_editing) _editArea() else _postBody(),
                      if (_post!.images.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _images(),
                      ],
                      const Divider(height: 32),
                      Text('评论 (${_comments.length})',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      _commentForm(),
                      const SizedBox(height: 8),
                      if (_comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('暂无评论', style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ..._comments.map(_commentTile),
                    ],
                  ),
      ),
    );
  }

  Widget _postHeader() {
    final p = _post!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (p.isPinned) ...[_tag('置顶', AppColors.danger), const SizedBox(width: 8)],
            Expanded(
              child: Text('${p.displayName} 的动态',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _tag(p.categoryDisplay, AppColors.info),
            const SizedBox(width: 8),
            Text(TimeFormat.short(p.createdAt),
                style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
            const Spacer(),
            if (_isAuthor && !_editing) ...[
              TextButton(
                style: _denseBtn(),
                onPressed: _startEdit,
                child: const Text('编辑', style: TextStyle(fontSize: 13)),
              ),
              TextButton(
                style: _denseBtn(color: AppColors.danger),
                onPressed: _deletePost,
                child: const Text('删除', style: TextStyle(fontSize: 13)),
              ),
            ],
            ReportButton(targetType: ReportTargetType.post, objectId: p.id),
          ],
        ),
      ],
    );
  }

  Widget _postBody() {
    return Text(_post!.content, style: const TextStyle(height: 1.8, color: AppColors.textPrimary));
  }

  Widget _editArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(controller: _editContent, maxLines: 4),
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedButton(
              onPressed: _saving ? null : _saveEdit,
              child: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('保存'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () => setState(() => _editing = false), child: const Text('取消')),
          ],
        ),
      ],
    );
  }

  Widget _images() {
    return Column(
      children: [
        for (final url in _post!.images)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  color: AppColors.avatarPlaceholderBg,
                  child: const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.textTertiary)),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _commentForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _newComment,
          maxLines: 2,
          decoration: const InputDecoration(hintText: '发表评论...'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _modeSelector(),
            const Spacer(),
            ElevatedButton(
              onPressed: _postingComment ? null : _submitComment,
              child: _postingComment
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('发表'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _commentTile(CommentItem comment) {
    final isMine = comment.authorId == _myAccountId;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6)))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _commentMetaRow(
            name: comment.displayName,
            createdAt: comment.createdAt,
            isMine: isMine,
            commentId: comment.id,
            onReply: () => _startReply(comment.id, comment.displayName),
          ),
          const SizedBox(height: 4),
          Text(comment.content, style: const TextStyle(height: 1.6, color: AppColors.textContent)),
          if (_replyingTo == comment.id) _replyForm(comment.id),
          if (comment.replies.isNotEmpty) _repliesList(comment.replies),
        ],
      ),
    );
  }

  Widget _repliesList(List<CommentReply> replies) {
    return Container(
      margin: const EdgeInsets.only(top: 8, left: 8),
      padding: const EdgeInsets.only(left: 12),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.border, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final reply in replies) _replyTile(reply),
        ],
      ),
    );
  }

  Widget _replyTile(CommentReply reply) {
    final isMine = reply.authorId == _myAccountId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(reply.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              if (reply.replyToDisplayName.isNotEmpty)
                Text('回复 ${reply.replyToDisplayName}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              Text(TimeFormat.short(reply.createdAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
            ],
          ),
          Row(
            children: [
              if (isMine)
                TextButton(
                  style: _denseBtn(color: AppColors.danger),
                  onPressed: () => _deleteComment(reply.id),
                  child: const Text('删除', style: TextStyle(fontSize: 13)),
                ),
              ReportButton(targetType: ReportTargetType.comment, objectId: reply.id),
              TextButton(
                style: _denseBtn(),
                onPressed: () => _startReply(reply.id, reply.displayName),
                child: const Text('回复', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          Text(reply.content, style: const TextStyle(height: 1.6, color: AppColors.textContent)),
          if (_replyingTo == reply.id) _replyForm(reply.id),
        ],
      ),
    );
  }

  Widget _commentMetaRow({
    required String name,
    required String? createdAt,
    required bool isMine,
    required int commentId,
    required VoidCallback onReply,
  }) {
    return Row(
      children: [
        Flexible(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        Text(TimeFormat.short(createdAt),
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
        const Spacer(),
        if (isMine)
          TextButton(
            style: _denseBtn(color: AppColors.danger),
            onPressed: () => _deleteComment(commentId),
            child: const Text('删除', style: TextStyle(fontSize: 13)),
          ),
        ReportButton(targetType: ReportTargetType.comment, objectId: commentId),
        TextButton(style: _denseBtn(), onPressed: onReply, child: const Text('回复', style: TextStyle(fontSize: 13))),
      ],
    );
  }

  Widget _replyForm(int targetId) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _replyContent,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: _replyTargetName.isEmpty ? '回复...' : '回复 $_replyTargetName...',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _modeSelector(),
              const Spacer(),
              ElevatedButton(
                onPressed: _postingReply ? null : () => _submitReply(targetId),
                child: _postingReply
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('回复'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _cancelReply, child: const Text('取消')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: DisplayMode.values.map((m) {
        final selected = _commentMode == m;
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: ChoiceChip(
            label: Text(m.label, style: const TextStyle(fontSize: 12)),
            selected: selected,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            selectedColor: AppColors.primary.withValues(alpha: 0.12),
            onSelected: (_) => setState(() => _commentMode = m),
          ),
        );
      }).toList(),
    );
  }

  ButtonStyle _denseBtn({Color? color}) => TextButton.styleFrom(
        foregroundColor: color ?? AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );

  Widget _tag(String text, Color color) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}
