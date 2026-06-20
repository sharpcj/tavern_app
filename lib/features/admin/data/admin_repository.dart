import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'admin_models.dart';

/// 管理后台接口仓库。
/// 注意：管理接口前缀为 /v1/admin/（不同于 /v1/ 前缀，后缀不带 v1 的是 admin 专用路径）。
class AdminRepository {
  AdminRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  // -- 用户管理 --
  Future<Paginated<AdminUser>> fetchUsers({String? status, String? role, int page = 1}) async {
    final resp = await _dio.get<dynamic>('/v1/admin/users/', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (role != null && role.isNotEmpty) 'role': role,
      'page': page,
    });
    return Paginated.fromAny(resp.data, AdminUser.fromJson);
  }

  Future<void> updateUser(String accountId, {String? role, String? accountStatus}) async {
    final data = <String, dynamic>{};
    if (role != null) data['role'] = role;
    if (accountStatus != null) data['account_status'] = accountStatus;
    if (data.isNotEmpty) await _dio.patch<dynamic>('/v1/admin/users/$accountId/', data: data);
  }

  // -- 用户审核 --
  Future<List<AdminUser>> fetchPendingReviews() async {
    final resp = await _dio.get<dynamic>('/v1/admin/users/review/');
    return Paginated.fromAny(resp.data, AdminUser.fromJson).results;
  }

  Future<void> reviewUser(String accountId, String action, {String? reason}) async {
    await _dio.post<dynamic>('/v1/admin/users/$accountId/review-action/',
        data: {'action': action, if (reason != null && reason.isNotEmpty) 'reason': reason});
  }

  // -- 内容管理 --
  Future<Paginated<AdminContentItem>> fetchContents(String tab) async {
    final paths = {'posts': 'posts', 'comments': 'comments', 'photos': 'photos', 'albums': 'albums'};
    final path = paths[tab] ?? 'posts';
    final resp = await _dio.get<dynamic>('/v1/admin/contents/$path/');
    return Paginated.fromAny(resp.data, AdminContentItem.fromJson);
  }

  Future<void> hideContent(String tab, int id) async {
    final paths = {'posts': 'posts', 'comments': 'comments', 'photos': 'photos', 'albums': 'albums'};
    await _dio.post<dynamic>('/v1/admin/contents/${paths[tab] ?? tab}/$id/hide/');
  }

  Future<void> deleteContent(String tab, int id) async {
    if (tab == 'photos' || tab == 'albums') return; // 照片/相册只支持隐藏不支持删除
    await _dio.post<dynamic>('/v1/admin/contents/$tab/$id/delete/');
  }

  // -- 活动管理 --
  Future<Paginated<AdminActivityItem>> fetchActivities({String? status}) async {
    final resp = await _dio.get<dynamic>('/v1/admin/activities/', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
    });
    return Paginated.fromAny(resp.data, AdminActivityItem.fromJson);
  }

  Future<void> updateActivityStatus(int id, String status) async {
    await _dio.post<dynamic>('/v1/admin/activities/$id/update-status/', data: {'status': status});
  }

  Future<void> deleteActivity(int id, String reason) async {
    await _dio.post<dynamic>('/v1/admin/activities/$id/delete/', data: {'reason': reason});
  }

  // -- 举报处理 --
  Future<Paginated<ReportItem>> fetchReports({String? status}) async {
    final resp = await _dio.get<dynamic>('/v1/admin/reports/', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      'page_size': 50,
    });
    return Paginated.fromAny(resp.data, ReportItem.fromJson);
  }

  Future<void> handleReport(int id, String actionType, {String reason = ''}) async {
    await _dio.post<dynamic>('/v1/admin/reports/$id/handle/', data: {
      'action_type': actionType, 'reason': reason,
    });
  }

  // -- 操作日志 --
  Future<List<AuditLogItem>> fetchAuditLogs() async {
    final resp = await _dio.get<dynamic>('/v1/admin/audit-logs/');
    final data = resp.data;
    final raw = data is Map<String, dynamic> ? data['results'] as List<dynamic>? ?? [] : data as List<dynamic>? ?? [];
    return raw.whereType<Map<String, dynamic>>().map(AuditLogItem.fromJson).toList();
  }
}
