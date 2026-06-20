import 'package:freezed_annotation/freezed_annotation.dart';

part 'admin_models.freezed.dart';
part 'admin_models.g.dart';

/// 管理端用户信息。
@freezed
class AdminUser with _$AdminUser {
  const factory AdminUser({
    required int id,
    @JsonKey(name: 'account_id') @Default('') String accountId,
    @Default('') String email,
    @JsonKey(name: 'real_name') @Default('') String realName,
    @JsonKey(name: 'high_school') @Default('') String highSchool,
    @JsonKey(name: 'high_school_class') @Default('') String highSchoolClass,
    @Default('') String nickname,
    @Default('classmate') String role,
    @JsonKey(name: 'role_display') @Default('') String roleDisplay,
    @JsonKey(name: 'review_status') @Default('pending') String reviewStatus,
    @JsonKey(name: 'review_status_display') @Default('') String reviewStatusDisplay,
    @JsonKey(name: 'account_status') @Default('normal') String accountStatus,
    @JsonKey(name: 'account_status_display') @Default('') String accountStatusDisplay,
    @JsonKey(name: 'review_note') @Default('') String reviewNote,
    @JsonKey(name: 'review_message') @Default('') String reviewMessage,
    @JsonKey(name: 'reviewed_by') int? reviewedBy,
    @JsonKey(name: 'reviewed_at') String? reviewedAt,
    @JsonKey(name: 'date_joined') String? dateJoined,
    @JsonKey(name: 'extra_info') @Default('') String extraInfo,
  }) = _AdminUser;
  factory AdminUser.fromJson(Map<String, dynamic> json) => _$AdminUserFromJson(json);
}

/// 管理端内容项（动态/评论/照片/相册，字段随类型不同）。
@freezed
class AdminContentItem with _$AdminContentItem {
  const factory AdminContentItem({
    required int id,
    @JsonKey(name: 'author_name') String? authorName,
    @JsonKey(name: 'uploader_name') String? uploaderName,
    @JsonKey(name: 'creator_name') String? creatorName,
    String? content,
    String? caption,
    String? title,
    @JsonKey(name: 'album_title') String? albumTitle,
    @Default('') String status,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _AdminContentItem;
  factory AdminContentItem.fromJson(Map<String, dynamic> json) => _$AdminContentItemFromJson(json);
}

extension AdminContentItemX on AdminContentItem {
  String get nameDisplay => authorName ?? uploaderName ?? creatorName ?? '';
  String get contentDisplay => content ?? caption ?? title ?? albumTitle ?? '';
}

/// 管理端活动列表项。
@freezed
class AdminActivityItem with _$AdminActivityItem {
  const factory AdminActivityItem({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'activity_type') @Default('') String activityType,
    @JsonKey(name: 'initiator_name') @Default('') String initiatorName,
    @Default('') String status,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _AdminActivityItem;
  factory AdminActivityItem.fromJson(Map<String, dynamic> json) => _$AdminActivityItemFromJson(json);
}

/// 管理端举报项。
@freezed
class ReportItem with _$ReportItem {
  const factory ReportItem({
    required int id,
    @JsonKey(name: 'reporter_name') @Default('') String reporterName,
    @JsonKey(name: 'target_type') @Default('') String targetType,
    @JsonKey(name: 'object_id') required int objectId,
    @JsonKey(name: 'target_label') @Default('') String targetLabel,
    @Default('') String reason,
    @JsonKey(name: 'reason_display') @Default('') String reasonDisplay,
    @Default('') String description,
    @Default('pending') String status,
    @JsonKey(name: 'status_display') @Default('') String statusDisplay,
    @JsonKey(name: 'handled_by_name') String? handledByName,
    @JsonKey(name: 'handled_at') String? handledAt,
    @JsonKey(name: 'handle_note') @Default('') String handleNote,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _ReportItem;
  factory ReportItem.fromJson(Map<String, dynamic> json) => _$ReportItemFromJson(json);
}

/// 操作日志项。
@freezed
class AuditLogItem with _$AuditLogItem {
  const factory AuditLogItem({
    required int id,
    @JsonKey(name: 'actor_name') @Default('') String actorName,
    @Default('') String action,
    @JsonKey(name: 'target_type') String? targetType,
    @JsonKey(name: 'target_object_id') int? targetObjectId,
    @Default('') String reason,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _AuditLogItem;
  factory AuditLogItem.fromJson(Map<String, dynamic> json) => _$AuditLogItemFromJson(json);
}
