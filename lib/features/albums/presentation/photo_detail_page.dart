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
import '../../auth/application/auth_notifier.dart';
import '../application/albums_providers.dart';
import '../data/album_models.dart';
import 'album_image.dart';

/// 照片详情页（对齐 Web PhotoDetailPage，含两级扁平评论 + 上一张/下一张导航）。
class PhotoDetailPage extends ConsumerStatefulWidget {
  const PhotoDetailPage({super.key, required this.photoId});
  final int photoId;
  @override
  ConsumerState<PhotoDetailPage> createState() => _PhotoDetailPageState();
}

class _PhotoDetailPageState extends ConsumerState<PhotoDetailPage> {
  PhotoDetail? _p;
  List<PhotoListItem> _siblings = [];
  bool _loading = true;

  // Comments
  DisplayMode _commentMode = DisplayMode.realName;
  final _newComment = TextEditingController();
  bool _posting = false;
  int? _replyingTo;
  String _replyTarget = '';
  final _replyContent = TextEditingController();
  bool _postingReply = false;

  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = ref.listenManual(realtimeEventStreamProvider, (p, n) {
      final ev = n.value; if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.photoCommentCreated && ev.payload['photo_id'] == widget.photoId) _load(showLoading: false);
      if (ev.typeEnum == RealtimeEventType.albumPhotoCreated && ev.payload['album_id'] == _p?.album) _load(showLoading: false);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() { _sub?.close(); _newComment.dispose(); _replyContent.dispose(); super.dispose(); }

  String? get _myId => ref.read(authProvider).currentUser?.accountId;

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading && mounted) setState(() => _loading = true);
    try {
      _p = await ref.read(albumsRepositoryProvider).fetchPhotoDetail(widget.photoId);
      if (_p != null) {
        final album = await ref.read(albumsRepositoryProvider).fetchDetail(_p!.album);
        _siblings = album.photos;
      }
    } catch (_) {}
    if (mounted && showLoading) setState(() => _loading = false);
  }

  int? get _prevId {
    if (_siblings.isEmpty) return null;
    final idx = _siblings.indexWhere((s) => s.id == widget.photoId);
    return idx > 0 ? _siblings[idx - 1].id : null;
  }

  int? get _nextId {
    if (_siblings.isEmpty) return null;
    final idx = _siblings.indexWhere((s) => s.id == widget.photoId);
    return idx >= 0 && idx < _siblings.length - 1 ? _siblings[idx + 1].id : null;
  }

  Future<void> _submitComment() async {
    if (_newComment.text.trim().isEmpty) return;
    setState(() => _posting = true);
    try { await ref.read(albumsRepositoryProvider).createPhotoComment(widget.photoId, _newComment.text.trim(), _commentMode.value); _newComment.clear(); await _load(showLoading: false); }
    catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).message); }
    if (mounted) setState(() => _posting = false);
  }

  void _startReply(int id, String name) => setState(() { _replyingTo = id; _replyTarget = name; _replyContent.clear(); });
  void _cancelReply() => setState(() { _replyingTo = null; _replyTarget = ''; _replyContent.clear(); });

  Future<void> _submitReply(int commentId) async {
    if (_replyContent.text.trim().isEmpty) return;
    setState(() => _postingReply = true);
    try { await ref.read(albumsRepositoryProvider).replyToPhotoComment(commentId, _replyContent.text.trim(), _commentMode.value); _cancelReply(); await _load(showLoading: false); }
    catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).message); }
    if (mounted) setState(() => _postingReply = false);
  }

  Future<void> _deleteComment(int commentId) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('确认'), content: const Text('确定删除这条评论？'), actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定', style: TextStyle(color: AppColors.danger))),
    ])) ?? false;
    if (!ok) return;
    try { await ref.read(albumsRepositoryProvider).deletePhotoComment(commentId); await _load(showLoading: false); if (mounted) AppSnackbar.success(context, '已删除'); }
    catch (e) { if (mounted) AppSnackbar.error(context, asApiException(e).message); }
  }

  /// 全屏查看大图：黑底，支持捏合 / 双击缩放、拖动平移，点击关闭。
  void _openFullscreen(String url) {
    if (url.isEmpty) return;
    Navigator.of(context).push(PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, __, ___) => _FullscreenImage(url: url),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('照片详情')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _p == null ? const Center(child: Text('照片不存在')) : SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            TextButton.icon(
              onPressed: _prevId != null ? () => context.go(AppRoutes.photoOf(_prevId!)) : null,
              icon: const Icon(Icons.chevron_left, size: 18), label: const Text('上一张'),
            ),
            const Spacer(),
            Text('${_siblings.indexWhere((s) => s.id == widget.photoId) + 1} / ${_siblings.length}', style: const TextStyle(color: AppColors.textSecondary)),
            const Spacer(),
            TextButton.icon(
              onPressed: _nextId != null ? () => context.go(AppRoutes.photoOf(_nextId!)) : null,
              icon: const Icon(Icons.chevron_right, size: 18), label: const Text('下一张'),
            ),
          ]),
          GestureDetector(
            onTap: () => _openFullscreen(_p!.imageUrl),
            child: ClipRRect(borderRadius: BorderRadius.circular(10), child: AlbumImage(url: _p!.imageUrl, fit: BoxFit.contain)),
          ),
          const SizedBox(height: 8),
          Text(_p!.caption, style: TextStyle(color: _p!.caption.isNotEmpty ? AppColors.textContent : AppColors.textSecondary, height: 1.6)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text('上传人：${_p!.displayName} · ${TimeFormat.short(_p!.createdAt)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13), overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            ReportButton(targetType: ReportTargetType.photo, objectId: _p!.id),
          ]),
          const Divider(height: 32),
          Text('评论', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(controller: _newComment, maxLines: 2, decoration: const InputDecoration(hintText: '发表评论...')),
          const SizedBox(height: 8),
          Row(children: [_modeChip(), const Spacer(), ElevatedButton(onPressed: _posting ? null : _submitComment, child: _posting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('发表'))]),
          if (_p!.comments.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('暂无评论', style: TextStyle(color: AppColors.textSecondary))),
          ..._p!.comments.map((c) => _commentTile(c)),
        ])),
      ),
    );
  }

  Widget _modeChip() => Row(mainAxisSize: MainAxisSize.min, children: DisplayMode.values.map((m) {
        final sel = _commentMode == m;
        return Padding(padding: const EdgeInsets.only(right: 4), child: ChoiceChip(label: Text(m.label, style: const TextStyle(fontSize: 12)), selected: sel, showCheckmark: false, visualDensity: VisualDensity.compact, selectedColor: AppColors.primary.withValues(alpha: 0.12), onSelected: (_) => setState(() => _commentMode = m)));
      }).toList());

  Widget _commentTile(PhotoComment c) {
    final isMine = c.authorId == _myId;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _metaRow(c.displayName, c.createdAt, isMine: isMine, commentId: c.id, onReply: () => _startReply(c.id, c.displayName)),
        const SizedBox(height: 4),
        Text(c.content, style: const TextStyle(height: 1.6, color: AppColors.textContent)),
        if (_replyingTo == c.id) _replyForm(c.id),
        if (c.replies.isNotEmpty) _repliesList(c.replies),
      ]),
    );
  }

  Widget _repliesList(List<PhotoCommentReply> replies) => Container(margin: const EdgeInsets.only(top: 8, left: 8), padding: const EdgeInsets.only(left: 12), decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.border, width: 2))), child: Column(children: replies.map((r) => _replyTile(r)).toList()));

  Widget _replyTile(PhotoCommentReply r) {
    final isMine = r.authorId == _myId;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
        Text(r.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        if (r.replyToDisplayName.isNotEmpty) Text('回复 ${r.replyToDisplayName}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        Text(TimeFormat.short(r.createdAt), style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
      ]),
      Row(children: [
        if (isMine) TextButton(style: _dense(color: AppColors.danger), onPressed: () => _deleteComment(r.id), child: const Text('删除', style: TextStyle(fontSize: 12))),
        ReportButton(targetType: ReportTargetType.photoComment, objectId: r.id),
        TextButton(style: _dense(), onPressed: () => _startReply(r.id, r.displayName), child: const Text('回复', style: TextStyle(fontSize: 12))),
      ]),
      Text(r.content, style: const TextStyle(height: 1.6, color: AppColors.textContent)),
      if (_replyingTo == r.id) _replyForm(r.id),
    ]));
  }

  Widget _metaRow(String name, String? createdAt, {required bool isMine, required int commentId, required VoidCallback onReply}) => Row(children: [
        Flexible(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 6),
        Text(TimeFormat.short(createdAt), style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
        const Spacer(),
        if (isMine) TextButton(style: _dense(color: AppColors.danger), onPressed: () => _deleteComment(commentId), child: const Text('删除', style: TextStyle(fontSize: 12))),
        ReportButton(targetType: ReportTargetType.photoComment, objectId: commentId),
        TextButton(style: _dense(), onPressed: onReply, child: const Text('回复', style: TextStyle(fontSize: 12))),
      ]);

  Widget _replyForm(int targetId) => Padding(padding: const EdgeInsets.only(top: 6), child: Column(children: [
        TextField(controller: _replyContent, maxLines: 2, decoration: InputDecoration(hintText: _replyTarget.isEmpty ? '回复...' : '回复 $_replyTarget...')),
        const SizedBox(height: 6),
        Row(children: [_modeChip(), const Spacer(), ElevatedButton(onPressed: _postingReply ? null : () => _submitReply(targetId), child: _postingReply ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('回复')), const SizedBox(width: 8), OutlinedButton(onPressed: _cancelReply, child: const Text('取消'))]),
      ]));

  ButtonStyle _dense({Color? color}) => TextButton.styleFrom(foregroundColor: color ?? AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 28), tapTargetSize: MaterialTapTargetSize.shrinkWrap);
}

/// 全屏图片查看器：黑底，支持捏合缩放、双击放大/复位、拖动平移；点击空白处关闭。
class _FullscreenImage extends StatefulWidget {
  const _FullscreenImage({required this.url});
  final String url;
  @override
  State<_FullscreenImage> createState() => _FullscreenImageState();
}

class _FullscreenImageState extends State<_FullscreenImage> {
  final TransformationController _controller = TransformationController();
  TapDownDetails? _doubleTapDetails;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _handleDoubleTap() {
    if (_controller.value != Matrix4.identity()) {
      // 已放大 → 复位
      _controller.value = Matrix4.identity();
    } else {
      // 以双击位置为中心放大到 2.5x
      final pos = _doubleTapDetails?.localPosition;
      const scale = 2.5;
      if (pos == null) {
        _controller.value = Matrix4.identity()..scaleByDouble(scale, scale, scale, 1);
      } else {
        _controller.value = Matrix4.identity()
          ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
          ..scaleByDouble(scale, scale, scale, 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        // 单击空白关闭。
        GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          onDoubleTapDown: (d) => _doubleTapDetails = d,
          onDoubleTap: _handleDoubleTap,
          child: SizedBox.expand(
            child: InteractiveViewer(
              transformationController: _controller,
              minScale: 1,
              maxScale: 5,
              child: Center(child: AlbumImage(url: widget.url, fit: BoxFit.contain)),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8, right: 8,
          child: IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ]),
    );
  }
}
