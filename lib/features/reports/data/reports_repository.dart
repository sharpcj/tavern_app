import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/enums/app_enums.dart';

/// 举报接口仓库（提交举报；管理端处理见 M6）。
class ReportsRepository {
  ReportsRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  /// 提交举报：POST /v1/reports/。
  Future<void> createReport({
    required ReportTargetType targetType,
    required int objectId,
    required ReportReason reason,
    String description = '',
  }) async {
    await _dio.post<dynamic>('/v1/reports/', data: {
      'target_type': targetType.value,
      'object_id': objectId,
      'reason': reason.value,
      'description': description,
    });
  }
}
