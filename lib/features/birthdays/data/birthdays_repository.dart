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

  Future<List<BirthdayWish>> fetchWishes({int pageSize = 50}) async {
    final resp = await _dio.get<dynamic>('/v1/birthdays/wishes/', queryParameters: {'page_size': pageSize});
    return Paginated.fromAny(resp.data, BirthdayWish.fromJson).results;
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
