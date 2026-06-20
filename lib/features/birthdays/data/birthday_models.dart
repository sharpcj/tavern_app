import 'package:freezed_annotation/freezed_annotation.dart';

part 'birthday_models.freezed.dart';
part 'birthday_models.g.dart';

@freezed
class BirthdayClassmate with _$BirthdayClassmate {
  const factory BirthdayClassmate({
    @JsonKey(name: 'account_id') required String accountId,
    @JsonKey(name: 'real_name') @Default('') String realName,
    @Default('') String nickname,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @JsonKey(name: 'avatar_url') @Default('') String avatarUrl,
    @Default('') String city,
    @JsonKey(name: 'birthday_month') @Default(0) int birthdayMonth,
  }) = _BirthdayClassmate;
  factory BirthdayClassmate.fromJson(Map<String, dynamic> json) => _$BirthdayClassmateFromJson(json);
}

@freezed
class BirthdayWish with _$BirthdayWish {
  const factory BirthdayWish({
    required int id,
    @JsonKey(name: 'recipient_account_id') String? recipientAccountId,
    @JsonKey(name: 'recipient_name') @Default('') String recipientName,
    @JsonKey(name: 'display_name') @Default('') String displayName,
    @Default('') String content,
    @JsonKey(name: 'display_mode') @Default('real_name') String displayMode,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _BirthdayWish;
  factory BirthdayWish.fromJson(Map<String, dynamic> json) => _$BirthdayWishFromJson(json);
}
