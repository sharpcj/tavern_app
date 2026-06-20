import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'announcement_models.dart';

/// 公告接口仓库。
class AnnouncementsRepository {
  AnnouncementsRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<Paginated<AnnouncementListItem>> fetchList({int page = 1, int pageSize = 20}) async {
    final resp = await _dio.get<dynamic>('/v1/announcements/', queryParameters: {'page': page, 'page_size': pageSize});
    return Paginated.fromAny(resp.data, AnnouncementListItem.fromJson);
  }

  Future<AnnouncementDetail> fetchDetail(int id) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/announcements/$id/');
    return AnnouncementDetail.fromJson(resp.data!);
  }

  Future<AnnouncementDetail> create(Map<String, dynamic> payload) async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/announcements/', data: payload);
    return AnnouncementDetail.fromJson(resp.data!);
  }

  Future<void> delete(int id) async {
    await _dio.delete<dynamic>('/v1/announcements/$id/');
  }

  Future<AnnouncementDetail> confirmRead(int id) async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/announcements/$id/read-confirm/');
    return AnnouncementDetail.fromJson(resp.data!);
  }
}
