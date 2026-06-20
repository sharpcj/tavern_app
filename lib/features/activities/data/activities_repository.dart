import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'activity_models.dart';

/// 活动接口仓库。
class ActivitiesRepository {
  ActivitiesRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<Paginated<ActivityListItem>> fetchList({String? status, int page = 1, int pageSize = 20}) async {
    final resp = await _dio.get<dynamic>('/v1/activities/', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      'page': page,
      'page_size': pageSize,
    });
    return Paginated.fromAny(resp.data, ActivityListItem.fromJson);
  }

  Future<ActivityDetail> fetchDetail(int id) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/activities/$id/');
    return ActivityDetail.fromJson(resp.data!);
  }

  Future<ActivityDetail> create(Map<String, dynamic> payload) async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/activities/', data: payload);
    return ActivityDetail.fromJson(resp.data!);
  }

  Future<void> signup(int id, {required int participantCount, required bool bringGuests, String note = ''}) async {
    await _dio.post<dynamic>('/v1/activities/$id/signup/',
        data: {'participant_count': participantCount, 'bring_guests': bringGuests, 'note': note});
  }

  Future<void> vote(int id, List<int> optionIds) async {
    await _dio.post<dynamic>('/v1/activities/$id/vote/', data: {'option_ids': optionIds});
  }

  Future<void> fillChain(int id, {required bool willAttend, required int participantCount, String note = ''}) async {
    await _dio.post<dynamic>('/v1/activities/$id/chain/',
        data: {'will_attend': willAttend, 'participant_count': participantCount, 'note': note});
  }
}
