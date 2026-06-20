import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import 'current_user.dart';

/// 注册请求体（RegisterPayload）。
class RegisterPayload {
  RegisterPayload({
    required this.email,
    required this.password,
    required this.passwordConfirm,
    required this.realName,
    required this.nickname,
    required this.highSchool,
    required this.highSchoolClass,
    this.extraInfo,
  });

  final String email;
  final String password;
  final String passwordConfirm;
  final String realName;
  final String nickname;
  final String highSchool;
  final String highSchoolClass;
  final String? extraInfo;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'password_confirm': passwordConfirm,
        'real_name': realName,
        'nickname': nickname,
        'high_school': highSchool,
        'high_school_class': highSchoolClass,
        if (extraInfo != null && extraInfo!.isNotEmpty) 'extra_info': extraInfo,
      };
}

/// 认证相关接口仓库。
class AuthRepository {
  AuthRepository(this._client);

  final DioClient _client;
  Dio get _dio => _client.dio;

  /// 登录：POST /v1/auth/token/ → { access, refresh }。
  Future<({String access, String refresh})> login({
    required String email,
    required String password,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/auth/token/',
      data: {'email': email, 'password': password},
    );
    final data = resp.data!;
    return (access: data['access'] as String, refresh: data['refresh'] as String);
  }

  /// 注册：POST /v1/auth/register/（不返回 token，需等待审核）。
  Future<void> register(RegisterPayload payload) async {
    await _dio.post<Map<String, dynamic>>(
      '/v1/auth/register/',
      data: payload.toJson(),
    );
  }

  /// 当前用户：GET /v1/auth/me/。
  Future<CurrentUser> me() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/auth/me/');
    return CurrentUser.fromJson(resp.data!);
  }
}
