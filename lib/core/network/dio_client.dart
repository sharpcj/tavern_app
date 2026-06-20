import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// 刷新失败回调：拦截器无法刷新 token 时通知上层（清空登录态 + 跳登录）。
typedef OnAuthFailure = void Function();

/// dio 客户端封装。
///
/// 拦截器职责：
/// 1. 请求拦截：自动注入 `Authorization: Bearer <access>`（登录/注册/刷新接口除外）。
/// 2. 响应错误拦截：
///    - 401：用 refresh 刷新 access（并发请求只触发一次刷新，其余排队等待结果后重放）；
///      刷新成功重放原请求；刷新失败 → 清空 token + 触发 onAuthFailure。
///    - 其它错误 → 映射为 ApiException，携带后端错误码字符串。
class DioClient {
  DioClient({required TokenStorage tokenStorage, OnAuthFailure? onAuthFailure})
      : _tokenStorage = tokenStorage,
        _onAuthFailure = onAuthFailure {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(milliseconds: AppConfig.connectTimeoutMs),
        receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeoutMs),
        headers: {'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  late final Dio _dio;
  final TokenStorage _tokenStorage;
  OnAuthFailure? _onAuthFailure;

  /// 单例化的刷新 Future，确保并发 401 只触发一次刷新。
  Future<String?>? _refreshing;

  Dio get dio => _dio;

  /// 允许在 AuthNotifier 构建后注入失败回调。
  set onAuthFailure(OnAuthFailure? cb) => _onAuthFailure = cb;

  /// 无需注入 Authorization 的路径片段（登录/注册/刷新本身）。
  static const _noAuthPaths = [
    '/v1/auth/token/',
    '/v1/auth/token/refresh/',
    '/v1/auth/register/',
  ];

  bool _isNoAuthPath(String path) => _noAuthPaths.any(path.contains);

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isNoAuthPath(options.path)) {
      final access = await _tokenStorage.readAccess();
      if (access != null && access.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $access';
      }
    }
    handler.next(options);
  }

  Future<void> _onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    final statusCode = response?.statusCode;

    // 401 且非刷新/登录接口本身 → 尝试刷新后重放。
    if (statusCode == 401 && !_isNoAuthPath(err.requestOptions.path)) {
      try {
        final newAccess = await _ensureRefreshed();
        if (newAccess != null) {
          // 重放原请求，带上新 access。
          final retried = await _retry(err.requestOptions, newAccess);
          return handler.resolve(retried);
        }
      } catch (_) {
        // 刷新失败，继续走下面的失败处理。
      }
      // 刷新失败：清空 token + 通知上层。
      await _tokenStorage.clear();
      _onAuthFailure?.call();
      return handler.next(_toDioException(err, _mapError(err)));
    }

    return handler.next(_toDioException(err, _mapError(err)));
  }

  /// 确保只触发一次刷新，并发请求共享同一个 Future。
  Future<String?> _ensureRefreshed() {
    _refreshing ??= _doRefresh().whenComplete(() {
      _refreshing = null;
    });
    return _refreshing!;
  }

  Future<String?> _doRefresh() async {
    final refresh = await _tokenStorage.readRefresh();
    if (refresh == null || refresh.isEmpty) return null;

    // 用独立 Dio 实例避免拦截器递归。
    final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    final resp = await refreshDio.post<Map<String, dynamic>>(
      '/v1/auth/token/refresh/',
      data: {'refresh': refresh},
    );
    final data = resp.data;
    if (data == null) return null;
    final newAccess = data['access'] as String?;
    // 后端 ROTATE_REFRESH_TOKENS=*** refresh 必须用新值覆盖旧的。
    final newRefresh = data['refresh'] as String?;
    if (newAccess == null) return null;
    await _tokenStorage.saveTokens(
      access: newAccess,
      refresh: newRefresh ?? refresh,
    );
    return newAccess;
  }

  Future<Response<dynamic>> _retry(RequestOptions options, String access) {
    final headers = Map<String, dynamic>.from(options.headers)
      ..['Authorization'] = 'Bearer $access';
    return _dio.fetch(
      options.copyWith(headers: headers),
    );
  }

  DioException _toDioException(DioException original, ApiException mapped) {
    return original.copyWith(error: mapped);
  }

  /// 把 DioException 映射为 ApiException。
  ApiException _mapError(DioException err) {
    final response = err.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    String? backendCode;
    String? backendDetail;
    Map<String, List<String>>? fieldErrors;

    if (data is Map<String, dynamic>) {
      backendCode = data['code'] as String? ?? data['error_code'] as String?;
      final detail = data['detail'] ?? data['message'];
      if (detail is String) backendDetail = detail;
      // 字段级校验错误：{ field: [msg, ...] }
      final maybeFields = <String, List<String>>{};
      data.forEach((key, value) {
        if (value is List && value.every((e) => e is String)) {
          maybeFields[key] = value.cast<String>();
        }
      });
      if (maybeFields.isNotEmpty) fieldErrors = maybeFields;
    }

    // 优先用后端错误码；否则按状态码兜底。
    var code = ApiErrorCode.fromCode(backendCode);
    if (code == ApiErrorCode.unknown) {
      switch (statusCode) {
        case 401:
          code = ApiErrorCode.accountPendingReview; // 占位，由上层 me 判断真实状态
          break;
        case 403:
          code = ApiErrorCode.permissionDenied;
          break;
        case 404:
          code = ApiErrorCode.contentRemoved;
          break;
        case 400:
        case 422:
          code = ApiErrorCode.validationError;
          break;
        case 429:
          code = ApiErrorCode.rateLimited;
          break;
      }
    }

    // 401 无后端码时不强行当成待审核，回落到 unknown 网络提示。
    if (statusCode == 401 && backendCode == null) {
      code = ApiErrorCode.unknown;
    }

    final message = backendDetail?.isNotEmpty == true
        ? backendDetail!
        : (err.type == DioExceptionType.connectionTimeout ||
                err.type == DioExceptionType.receiveTimeout ||
                err.type == DioExceptionType.connectionError
            ? '网络连接异常，请检查网络后重试'
            : ApiException.defaultMessage(code));

    return ApiException(
      code: code,
      message: message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      raw: data,
    );
  }
}

/// 从任意捕获到的错误中提取 ApiException（统一上层处理）。
ApiException asApiException(Object error) {
  if (error is ApiException) return error;
  if (error is DioException) {
    final inner = error.error;
    if (inner is ApiException) return inner;
    return ApiException(
      code: ApiErrorCode.unknown,
      message: ApiException.defaultMessage(ApiErrorCode.unknown),
      statusCode: error.response?.statusCode,
    );
  }
  return ApiException(
    code: ApiErrorCode.unknown,
    message: ApiException.defaultMessage(ApiErrorCode.unknown),
  );
}
