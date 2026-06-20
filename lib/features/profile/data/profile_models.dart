import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_models.freezed.dart';
part 'profile_models.g.dart';

/// 个人资料（GET /v1/me/profile/）。
@freezed
class ProfileData with _$ProfileData {
  const factory ProfileData({
    @JsonKey(name: 'real_name') @Default('') String realName,
    @Default('') String nickname,
    @Default('') String email,
    @JsonKey(name: 'avatar_url') @Default('') String avatarUrl,
    @JsonKey(name: 'avatar_visible') @Default(true) bool avatarVisible,
    @JsonKey(name: 'real_name_visible') @Default(false) bool realNameVisible,
    @Default('') String city,
    @Default('') String occupation,
    @Default('') String bio,
    @JsonKey(name: 'birthday_month') int? birthdayMonth,
    @JsonKey(name: 'show_birthday') @Default(false) bool showBirthday,
    @Default('') String phone,
    @JsonKey(name: 'phone_visibility') @Default('only_me') String phoneVisibility,
    @Default('') String wechat,
    @JsonKey(name: 'wechat_visibility') @Default('only_me') String wechatVisibility,
    @JsonKey(name: 'email_visibility') @Default('only_me') String emailVisibility,
    @JsonKey(name: 'contact_visible_to') @Default([]) List<String> contactVisibleTo,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _ProfileData;

  factory ProfileData.fromJson(Map<String, dynamic> json) => _$ProfileDataFromJson(json);
}

/// 通讯录列表项（GET /v1/classmates/）。
@freezed
class ClassmateListItem with _$ClassmateListItem {
  const factory ClassmateListItem({
    @JsonKey(name: 'account_id') required String accountId,
    @JsonKey(name: 'real_name') @Default('') String realName,
    @Default('') String nickname,
    @JsonKey(name: 'avatar_url') @Default('') String avatarUrl,
    @Default('') String city,
    @Default('') String occupation,
    @Default('') String bio,
    @JsonKey(name: 'birthday_month') int? birthdayMonth,
  }) = _ClassmateListItem;

  factory ClassmateListItem.fromJson(Map<String, dynamic> json) => _$ClassmateListItemFromJson(json);
}

/// 同学详情（GET /v1/classmates/{account_id}/）。
@freezed
class ClassmateDetail with _$ClassmateDetail {
  const factory ClassmateDetail({
    @JsonKey(name: 'account_id') required String accountId,
    @JsonKey(name: 'real_name') @Default('') String realName,
    @Default('') String nickname,
    @JsonKey(name: 'avatar_url') @Default('') String avatarUrl,
    @Default('') String city,
    @Default('') String occupation,
    @Default('') String bio,
    @JsonKey(name: 'birthday_month') int? birthdayMonth,
    String? email,
    String? phone,
    String? wechat,
  }) = _ClassmateDetail;

  factory ClassmateDetail.fromJson(Map<String, dynamic> json) => _$ClassmateDetailFromJson(json);
}
