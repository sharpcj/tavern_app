import 'package:freezed_annotation/freezed_annotation.dart';

part 'post_models.freezed.dart';
part 'post_models.g.dart';

/// 动态列表项（GET /v1/posts/ 的 results）。
@freezed
class PostListItem with _$PostListItem {
  const factory PostListItem({
    required int id,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @Default([]) List<String> images,
    @Default('') String category,
    @JsonKey(name: 'category_display') @Default('') String categoryDisplay,
    @JsonKey(name: 'is_pinned') @Default(false) bool isPinned,
    @JsonKey(name: 'comment_count') @Default(0) int commentCount,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _PostListItem;

  factory PostListItem.fromJson(Map<String, dynamic> json) => _$PostListItemFromJson(json);
}

/// 动态详情（GET /v1/posts/{id}/）。
@freezed
class PostDetail with _$PostDetail {
  const factory PostDetail({
    required int id,
    @JsonKey(name: 'author_id') @Default('') String authorId,
    @JsonKey(name: 'author_real_name') @Default('') String authorRealName,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @Default([]) List<String> images,
    @Default('') String category,
    @JsonKey(name: 'category_display') @Default('') String categoryDisplay,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    @JsonKey(name: 'is_pinned') @Default(false) bool isPinned,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _PostDetail;

  factory PostDetail.fromJson(Map<String, dynamic> json) => _$PostDetailFromJson(json);
}

/// 评论回复（CommentReply）。
@freezed
class CommentReply with _$CommentReply {
  const factory CommentReply({
    required int id,
    @JsonKey(name: 'author_id') @Default('') String authorId,
    @JsonKey(name: 'author_real_name') @Default('') String authorRealName,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    int? parent,
    @JsonKey(name: 'reply_to') int? replyTo,
    @JsonKey(name: 'reply_to_display_name') @Default('') String replyToDisplayName,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _CommentReply;

  factory CommentReply.fromJson(Map<String, dynamic> json) => _$CommentReplyFromJson(json);
}

/// 顶层评论（CommentItem，含 replies 列表）。
@freezed
class CommentItem with _$CommentItem {
  const factory CommentItem({
    required int id,
    @JsonKey(name: 'author_id') @Default('') String authorId,
    @JsonKey(name: 'author_real_name') @Default('') String authorRealName,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    int? parent,
    @Default([]) List<CommentReply> replies,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _CommentItem;

  factory CommentItem.fromJson(Map<String, dynamic> json) => _$CommentItemFromJson(json);
}

/// 公告列表项（首页公告横幅用，完整模块见 M4）。
@freezed
class AnnouncementBannerItem with _$AnnouncementBannerItem {
  const factory AnnouncementBannerItem({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'is_pinned') @Default(false) bool isPinned,
    @JsonKey(name: 'require_read_confirm') @Default(false) bool requireReadConfirm,
    @JsonKey(name: 'is_read') @Default(false) bool isRead,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _AnnouncementBannerItem;

  factory AnnouncementBannerItem.fromJson(Map<String, dynamic> json) =>
      _$AnnouncementBannerItemFromJson(json);
}
