import 'package:freezed_annotation/freezed_annotation.dart';

part 'activity_models.freezed.dart';
part 'activity_models.g.dart';

/// 活动列表项（GET /v1/activities/）。
@freezed
class ActivityListItem with _$ActivityListItem {
  const factory ActivityListItem({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'activity_type') @Default('gathering') String activityType,
    @JsonKey(name: 'activity_type_display') @Default('') String activityTypeDisplay,
    @JsonKey(name: 'initiator_name') @Default('') String initiatorName,
    @Default('open') String status,
    @JsonKey(name: 'status_display') @Default('') String statusDisplay,
    @Default('') String location,
    @JsonKey(name: 'start_time') String? startTime,
    String? deadline,
    @JsonKey(name: 'signup_count') @Default(0) int signupCount,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _ActivityListItem;

  factory ActivityListItem.fromJson(Map<String, dynamic> json) => _$ActivityListItemFromJson(json);
}

/// 投票选项（VoteOption）。
@freezed
class VoteOption with _$VoteOption {
  const factory VoteOption({required int id, @Default('') String text, @Default(0) int order}) = _VoteOption;
  factory VoteOption.fromJson(Map<String, dynamic> json) => _$VoteOptionFromJson(json);
}

/// 报名项（SignupItem）。
@freezed
class SignupItem with _$SignupItem {
  const factory SignupItem({
    @JsonKey(name: 'real_name') @Default('') String realName,
    @JsonKey(name: 'participant_count') @Default(1) int participantCount,
    @JsonKey(name: 'bring_guests') @Default(false) bool bringGuests,
    @Default('') String note,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _SignupItem;

  factory SignupItem.fromJson(Map<String, dynamic> json) => _$SignupItemFromJson(json);
}

/// 投票结果（VoteResult）。
@freezed
class VoteResult with _$VoteResult {
  const factory VoteResult({
    @JsonKey(name: 'option_id') required int optionId,
    @Default('') String text,
    @Default(0) int count,
    List<String>? voters,
  }) = _VoteResult;

  factory VoteResult.fromJson(Map<String, dynamic> json) => _$VoteResultFromJson(json);
}

/// 接龙记录（ChainRecordItem）。
@freezed
class ChainRecordItem with _$ChainRecordItem {
  const factory ChainRecordItem({
    @JsonKey(name: 'real_name') @Default('') String realName,
    @JsonKey(name: 'will_attend') @Default(true) bool willAttend,
    @JsonKey(name: 'participant_count') @Default(1) int participantCount,
    @Default('') String note,
    @JsonKey(name: 'created_at') String? createdAt,
  }) = _ChainRecordItem;

  factory ChainRecordItem.fromJson(Map<String, dynamic> json) => _$ChainRecordItemFromJson(json);
}

/// 活动详情（GET /v1/activities/{id}/）。
@freezed
class ActivityDetail with _$ActivityDetail {
  const factory ActivityDetail({
    required int id,
    @Default('') String title,
    @JsonKey(name: 'activity_type') @Default('gathering') String activityType,
    @JsonKey(name: 'activity_type_display') @Default('') String activityTypeDisplay,
    @JsonKey(name: 'initiator_id') @Default('') String initiatorId,
    @JsonKey(name: 'initiator_name') @Default('') String initiatorName,
    @Default('') String description,
    @Default('') String location,
    @JsonKey(name: 'start_time') String? startTime,
    String? deadline,
    @JsonKey(name: 'max_participants') int? maxParticipants,
    @JsonKey(name: 'allow_guests') @Default(false) bool allowGuests,
    @JsonKey(name: 'contact_info') @Default('') String contactInfo,
    @Default('open') String status,
    @JsonKey(name: 'status_display') @Default('') String statusDisplay,
    @JsonKey(name: 'is_multi_choice') @Default(false) bool isMultiChoice,
    @JsonKey(name: 'show_voter_names') @Default(false) bool showVoterNames,
    @JsonKey(name: 'allow_vote_change') @Default(true) bool allowVoteChange,
    @JsonKey(name: 'vote_options') @Default([]) List<VoteOption> voteOptions,
    @Default([]) List<SignupItem> signups,
    @JsonKey(name: 'vote_results') @Default([]) List<VoteResult> voteResults,
    @JsonKey(name: 'chain_records') @Default([]) List<ChainRecordItem> chainRecords,
    @JsonKey(name: 'created_at') String? createdAt,
    @JsonKey(name: 'updated_at') String? updatedAt,
  }) = _ActivityDetail;

  factory ActivityDetail.fromJson(Map<String, dynamic> json) => _$ActivityDetailFromJson(json);
}
