import 'package:freezed_annotation/freezed_annotation.dart';

part 'announcement_models.freezed.dart';
part 'announcement_models.g.dart';

/// 公告列表项（GET /v1/announcements/）。
@freezed
class AnnouncementListItem with _$AnnouncementListItem {
  const factory AnnouncementListItem({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'publisher_name') @Default('') String publisherName,
    @JsonKey(name: 'is_pinned') @Default(false) bool isPinned,
    @JsonKey(name: 'require_read_confirm') @Default(false) bool requireReadConfirm,
    @JsonKey(name: 'expires_at') String? expiresAt,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'is_read') @Default(false) bool isRead,
  }) = _AnnouncementListItem;

  factory AnnouncementListItem.fromJson(Map<String, dynamic> json) => _$AnnouncementListItemFromJson(json);
}

/// 公告详情（GET /v1/announcements/{id}/）。
@freezed
class AnnouncementDetail with _$AnnouncementDetail {
  const factory AnnouncementDetail({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'publisher_name') @Default('') String publisherName,
    @JsonKey(name: 'is_pinned') @Default(false) bool isPinned,
    @JsonKey(name: 'require_read_confirm') @Default(false) bool requireReadConfirm,
    @JsonKey(name: 'expires_at') String? expiresAt,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'is_read') @Default(false) bool isRead,
    @Default('') String content,
    @JsonKey(name: 'pinned_at') String? pinnedAt,
    @Default('published') String status,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _AnnouncementDetail;

  factory AnnouncementDetail.fromJson(Map<String, dynamic> json) => _$AnnouncementDetailFromJson(json);
}
