/// 实时事件类型（RealtimeEventType，后端枚举）。
enum RealtimeEventType {
  postCreated('post.created'),
  postUpdated('post.updated'),
  commentCreated('comment.created'),
  albumPhotoCreated('album.photo.created'),
  photoCommentCreated('photo.comment.created'),
  announcementCreated('announcement.created'),
  activityUpdated('activity.updated'),
  notificationCreated('notification.created'),
  notificationRead('notification.read'),
  unknown('');

  const RealtimeEventType(this.value);
  final String value;

  static RealtimeEventType fromValue(String? v) => RealtimeEventType.values
      .firstWhere((e) => e.value == v, orElse: () => RealtimeEventType.unknown);
}

/// 实时事件（GET /v1/events/since/ 的 results 元素）。
class RealtimeEvent {
  RealtimeEvent({
    required this.id,
    required this.type,
    required this.targetType,
    required this.targetId,
    required this.payload,
    required this.createdAt,
  });

  final int id;
  final String type;
  final String targetType;

  /// 注意：openapi 中 target_id 为 string。
  final String targetId;
  final Map<String, dynamic> payload;
  final String? createdAt;

  RealtimeEventType get typeEnum => RealtimeEventType.fromValue(type);

  factory RealtimeEvent.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    return RealtimeEvent(
      id: json['id'] as int,
      type: json['type'] as String? ?? '',
      targetType: json['target_type'] as String? ?? '',
      targetId: (json['target_id'] ?? '').toString(),
      payload: rawPayload is Map<String, dynamic> ? rawPayload : <String, dynamic>{},
      createdAt: json['created_at'] as String?,
    );
  }
}

/// events/since 响应：`{ results, latest_cursor }`（非标准分页）。
class RealtimeBatch {
  RealtimeBatch({required this.results, required this.latestCursor});

  final List<RealtimeEvent> results;
  final int latestCursor;

  factory RealtimeBatch.fromJson(Map<String, dynamic> json) {
    final list = (json['results'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RealtimeEvent.fromJson)
        .toList(growable: false);
    return RealtimeBatch(
      results: list,
      latestCursor: json['latest_cursor'] as int? ?? 0,
    );
  }
}
