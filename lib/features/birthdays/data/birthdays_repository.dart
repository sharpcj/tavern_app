import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'birthday_models.dart';

class BirthdaysRepository {
  BirthdaysRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<List<BirthdayClassmate>> fetchCurrentMonth() async {
    final resp = await _dio.get<dynamic>('/v1/birthdays/current-month/');
    return Paginated.fromAny(resp.data, BirthdayClassmate.fromJson).results;
  }

  /// 祝福留言列表：GET /v1/birthdays/wishes/（分页）。
  Future<Paginated<BirthdayWish>> fetchWishes({int page = 1, int pageSize = 20}) async {
    final resp = await _dio.get<dynamic>('/v1/birthdays/wishes/',
        queryParameters: {'page': page, 'page_size': pageSize});
    return Paginated.fromAny(resp.data, BirthdayWish.fromJson);
  }

  Future<void> createWish({List<String>? recipientIds, required String content, required String displayMode}) async {
    await _dio.post<dynamic>('/v1/birthdays/wishes/', data: {
      if (recipientIds != null && recipientIds.isNotEmpty) 'recipient_account_ids': recipientIds,
      'content': content,
      'display_mode': displayMode,
    });
  }

  Future<void> deleteWish(int id) => _dio.delete<dynamic>('/v1/birthdays/wishes/$id/');
}
