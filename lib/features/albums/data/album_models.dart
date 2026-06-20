import 'package:freezed_annotation/freezed_annotation.dart';

part 'album_models.freezed.dart';
part 'album_models.g.dart';

/// 相册列表项（GET /v1/albums/）。
@freezed
class AlbumListItem with _$AlbumListItem {
  const factory AlbumListItem({
    required int id,
    @Default('') String title,
    @Default('') String description,
    @Default('memory') String category,
    @JsonKey(name: 'category_display') @Default('') String categoryDisplay,
    @JsonKey(name: 'creator_name') @Default('') String creatorName,
    int? activity,
    @JsonKey(name: 'cover_url') String? coverUrl,
    @JsonKey(name: 'photo_count') @Default(0) int photoCount,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _AlbumListItem;

  factory AlbumListItem.fromJson(Map<String, dynamic> json) => _$AlbumListItemFromJson(json);
}

/// 照片列表项（PhotoListItem）。
@freezed
class PhotoListItem with _$PhotoListItem {
  const factory PhotoListItem({
    required int id,
    required int album,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String caption,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    @JsonKey(name: 'image_url') @Default('') String imageUrl,
    @JsonKey(name: 'comment_count') @Default(0) int commentCount,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _PhotoListItem;

  factory PhotoListItem.fromJson(Map<String, dynamic> json) => _$PhotoListItemFromJson(json);
}

/// 照片评论回复（PhotoCommentReply，与动态评论结构一致）。
@freezed
class PhotoCommentReply with _$PhotoCommentReply {
  const factory PhotoCommentReply({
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
  }) = _PhotoCommentReply;
  factory PhotoCommentReply.fromJson(Map<String, dynamic> json) => _$PhotoCommentReplyFromJson(json);
}

/// 照片评论（PhotoComment，含 replies）。
@freezed
class PhotoComment with _$PhotoComment {
  const factory PhotoComment({
    required int id,
    @JsonKey(name: 'author_id') @Default('') String authorId,
    @JsonKey(name: 'author_real_name') @Default('') String authorRealName,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    int? parent,
    @Default([]) List<PhotoCommentReply> replies,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _PhotoComment;
  factory PhotoComment.fromJson(Map<String, dynamic> json) => _$PhotoCommentFromJson(json);
}

/// 相册详情（含照片列表）。
@freezed
class AlbumDetail with _$AlbumDetail {
  const factory AlbumDetail({
    required int id,
    @Default('') String title,
    @Default('') String description,
    @Default('memory') String category,
    @JsonKey(name: 'category_display') @Default('') String categoryDisplay,
    @JsonKey(name: 'creator_name') @Default('') String creatorName,
    int? activity,
    @JsonKey(name: 'cover_url') String? coverUrl,
    @JsonKey(name: 'photo_count') @Default(0) int photoCount,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'updated_at') String? updatedAt,
    @Default([]) List<PhotoListItem> photos,
  }) = _AlbumDetail;
  factory AlbumDetail.fromJson(Map<String, dynamic> json) => _$AlbumDetailFromJson(json);
}

/// 照片详情（含评论）。
@freezed
class PhotoDetail with _$PhotoDetail {
  const factory PhotoDetail({
    required int id,
    required int album,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String caption,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    @JsonKey(name: 'image_url') @Default('') String imageUrl,
    @JsonKey(name: 'comment_count') @Default(0) int commentCount,
    @JsonKey(name: 'created_at') String? createdAt,
    @Default([]) List<PhotoComment> comments,
  }) = _PhotoDetail;
  factory PhotoDetail.fromJson(Map<String, dynamic> json) => _$PhotoDetailFromJson(json);
}
