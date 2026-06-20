import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'profile_models.dart';

/// 个人资料与通讯录接口仓库。
class ProfileRepository {
  ProfileRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<ProfileData> fetchMyProfile() async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/me/profile/');
    return ProfileData.fromJson(resp.data!);
  }

  /// 更新资料（含头像时用 multipart，其余字段普通字段；只提交允许的字段）。
  Future<ProfileData> updateProfile({
    required String nickname,
    required String city,
    required String occupation,
    required String bio,
    required bool avatarVisible,
    required bool realNameVisible,
    int? birthdayMonth,
    required bool showBirthday,
    required String phone,
    required String phoneVisibility,
    required String wechat,
    required String wechatVisibility,
    required String emailVisibility,
    required List<String> contactVisibleTo,
    String? avatarPath,
  }) async {
    final Map<String, dynamic> body = {
      'nickname': nickname,
      'city': city,
      'occupation': occupation,
      'bio': bio,
      'avatar_visible': avatarVisible,
      'real_name_visible': realNameVisible,
      'birthday_month': birthdayMonth,
      'show_birthday': showBirthday,
      'phone': phone,
      'phone_visibility': phoneVisibility,
      'wechat': wechat,
      'wechat_visibility': wechatVisibility,
      'email_visibility': emailVisibility,
    };

    // contact_visible_to 多次 append（数组字段）。
    if (contactVisibleTo.isNotEmpty) {
      body['contact_visible_to'] = jsonEncode(contactVisibleTo);
    }

    FormData form;
    if (avatarPath != null) {
      form = FormData.fromMap(body);
      form.files.add(MapEntry(
        'avatar',
        await MultipartFile.fromFile(avatarPath, filename: avatarPath.split('/').last),
      ));
    } else {
      form = FormData.fromMap(body);
    }

    final resp = await _dio.patch<Map<String, dynamic>>('/v1/me/profile/',
        data: form,
        options: Options(sendTimeout: const Duration(seconds: 120), receiveTimeout: const Duration(seconds: 60)));
    return ProfileData.fromJson(resp.data!);
  }

  Future<Paginated<ClassmateListItem>> fetchClassmates({
    String? search,
    String? city,
    String? occupation,
    int page = 1,
    int pageSize = 20,
  }) async {
    final resp = await _dio.get<dynamic>('/v1/classmates/', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (city != null && city.isNotEmpty) 'city': city,
      if (occupation != null && occupation.isNotEmpty) 'occupation': occupation,
      'page': page,
      'page_size': pageSize,
    });
    return Paginated.fromAny(resp.data, ClassmateListItem.fromJson);
  }

  Future<ClassmateDetail> fetchClassmateDetail(String accountId) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/classmates/$accountId/');
    return ClassmateDetail.fromJson(resp.data!);
  }
}
