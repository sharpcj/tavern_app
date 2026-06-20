import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../shared/enums/app_enums.dart';

part 'current_user.freezed.dart';
part 'current_user.g.dart';

/// 当前用户（GET /v1/auth/me/）。
///
/// 字段严格对齐 openapi.yaml 的 CurrentUser schema。
@freezed
class CurrentUser with _$CurrentUser {
  const CurrentUser._();

  const factory CurrentUser({
    required int id,
    @JsonKey(name: 'account_id') required String accountId,
    required String email,
    @JsonKey(name: 'real_name') required String realName,
    @JsonKey(name: 'high_school') @Default('') String highSchool,
    @JsonKey(name: 'high_school_class') @Default('') String highSchoolClass,
    @Default('') String nickname,
    @JsonKey(name: 'extra_info') @Default('') String extraInfo,
    @Default('classmate') String role,
    @JsonKey(name: 'role_display') @Default('') String roleDisplay,
    @JsonKey(name: 'review_status') @Default('pending') String reviewStatus,
    @JsonKey(name: 'review_status_display') @Default('') String reviewStatusDisplay,
    @JsonKey(name: 'account_status') @Default('normal') String accountStatus,
    @JsonKey(name: 'account_status_display') @Default('') String accountStatusDisplay,
    @JsonKey(name: 'review_message') @Default('') String reviewMessage,
    @JsonKey(name: 'date_joined') String? dateJoined,
  }) = _CurrentUser;

  factory CurrentUser.fromJson(Map<String, dynamic> json) => _$CurrentUserFromJson(json);

  UserRole get roleEnum => UserRole.fromValue(role);
  ReviewStatus get reviewStatusEnum => ReviewStatus.fromValue(reviewStatus);
  AccountStatus get accountStatusEnum => AccountStatus.fromValue(accountStatus);

  bool get isModeratorOrAbove => roleEnum.isModeratorOrAbove;
  bool get isReviewApproved => reviewStatusEnum == ReviewStatus.approved;
  bool get isAccountNormal => accountStatusEnum == AccountStatus.normal;
  bool get isAccountBanned => accountStatusEnum == AccountStatus.banned;
  bool get isAccountRestricted => accountStatusEnum == AccountStatus.restricted;

  /// 可进入内部社区：审核通过 + 账号正常。
  bool get canAccessInternal => isReviewApproved && isAccountNormal;
}
