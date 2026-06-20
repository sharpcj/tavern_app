import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import 'notification_models.dart';

class NotificationsRepository {
  NotificationsRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<({List<NotificationItem> items, int unreadCount})> fetchList({bool unreadOnly = false}) async {
    final results = await Future.wait([
      _dio.get<dynamic>('/v1/notifications/', queryParameters: {if (unreadOnly) 'unread': 'true'}),
      _dio.get<Map<String, dynamic>>('/v1/notifications/unread-count/'),
    ]);
    final list = (results[0].data as Map<String, dynamic>?)?['results'] as List<dynamic>? ?? [];
    final items = list.whereType<Map<String, dynamic>>().map(NotificationItem.fromJson).toList();
    final count = (results[1].data?['unread_count'] as int?) ?? 0;
    return (items: items, unreadCount: count);
  }

  Future<NotificationItem> markRead(int id) async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/notifications/$id/read/');
    return NotificationItem.fromJson(resp.data!);
  }

  Future<int> markAllRead() async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/notifications/read-all/');
    return resp.data?['updated'] as int? ?? 0;
  }
}
