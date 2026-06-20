import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_models.freezed.dart';
part 'notification_models.g.dart';

@freezed
class NotificationItem with _$NotificationItem {
  const factory NotificationItem({
    required int id,
    @JsonKey(name: 'notification_type') @Default('system') String notificationType,
    @JsonKey(name: 'notification_type_display') @Default('') String notificationTypeDisplay,
    @Default('') String title,
    @Default('') String content,
    @JsonKey(name: 'target_type') String? targetType,
    @JsonKey(name: 'target_object_id') int? targetObjectId,
    @JsonKey(name: 'target_url') String? targetUrl,
    @JsonKey(name: 'is_read') @Default(false) bool isRead,
    @JsonKey(name: 'read_at') String? readAt,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _NotificationItem;
  factory NotificationItem.fromJson(Map<String, dynamic> json) => _$NotificationItemFromJson(json);
}
