/// 后端返回的稳定错误码字符串。
///
/// 移动端据此给出对应中文提示与跳转。未列出的错误码兜底为友好提示。
enum ApiErrorCode {
  accountPendingReview('ACCOUNT_PENDING_REVIEW'),
  accountRejected('ACCOUNT_REJECTED'),
  accountBanned('ACCOUNT_BANNED'),
  permissionDenied('PERMISSION_DENIED'),
  contentRemoved('CONTENT_REMOVED'),
  validationError('VALIDATION_ERROR'),
  rateLimited('RATE_LIMITED'),
  unknown('UNKNOWN');

  const ApiErrorCode(this.code);
  final String code;

  static ApiErrorCode fromCode(String? code) => ApiErrorCode.values
      .firstWhere((e) => e.code == code, orElse: () => ApiErrorCode.unknown);
}

/// 统一 API 异常，携带后端错误码与友好中文提示。
class ApiException implements Exception {
  ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors,
    this.raw,
  });

  final ApiErrorCode code;

  /// 面向用户的中文提示。
  final String message;

  /// HTTP 状态码。
  final int? statusCode;

  /// 字段级校验错误（VALIDATION_ERROR 时可能存在）：字段名 -> 错误信息列表。
  final Map<String, List<String>>? fieldErrors;

  /// 原始响应体（调试用，不含敏感信息时可记录）。
  final Object? raw;

  bool get isAuthBlocked =>
      code == ApiErrorCode.accountPendingReview ||
      code == ApiErrorCode.accountRejected ||
      code == ApiErrorCode.accountBanned;

  /// 是否为网络层错误（断网 / 超时 / 连接失败）。
  ///
  /// 这类错误没有后端响应（statusCode 为空）且未匹配到业务错误码，
  /// 用它把「断网」和「业务报错」区分开，避免把断网误导成账号/格式问题。
  bool get isNetworkError =>
      statusCode == null && code == ApiErrorCode.unknown;

  /// 表单提交失败时的友好文案。
  ///
  /// 断网/网络异常 → 统一网络文案；否则用后端 detail（若有）或调用方的业务兜底文案，
  /// 避免断网时仍提示「请检查邮箱密码 / 图片格式」之类的误导信息。
  String submitMessage(String businessFallback) {
    if (isNetworkError) return message;
    if (code != ApiErrorCode.unknown) return message;
    return businessFallback;
  }

  /// 根据错误码生成默认中文提示。
  static String defaultMessage(ApiErrorCode code) {
    switch (code) {
      case ApiErrorCode.accountPendingReview:
        return '账号正在等待管理员审核';
      case ApiErrorCode.accountRejected:
        return '账号审核未通过';
      case ApiErrorCode.accountBanned:
        return '账号已被封禁';
      case ApiErrorCode.permissionDenied:
        return '无权限执行此操作';
      case ApiErrorCode.contentRemoved:
        return '内容已被删除或隐藏';
      case ApiErrorCode.validationError:
        return '提交的信息有误，请检查后重试';
      case ApiErrorCode.rateLimited:
        return '操作过于频繁，请稍后再试';
      case ApiErrorCode.unknown:
        return '操作失败，请稍后再试';
    }
  }

  @override
  String toString() => 'ApiException(code: ${code.code}, status: $statusCode, message: $message)';
}
