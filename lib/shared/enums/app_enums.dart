/// 跨 feature 复用的稳定枚举与"后端值 ↔ 中文展示"兜底映射。
///
/// 注意：展示文案优先用接口返回的 `*_display` 字段；本文件的中文映射仅作兜底
/// （接口未返回 display 时使用）。枚举值严格对齐 docs/api/openapi.yaml。
library;

/// 角色（RoleEnum）。
enum UserRole {
  classmate('classmate', '普通同学'),
  moderator('moderator', '管理会员'),
  superAdmin('super_admin', '超级管理员');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  static UserRole fromValue(String? v) =>
      UserRole.values.firstWhere((e) => e.value == v, orElse: () => UserRole.classmate);

  /// 管理会员或以上（对齐 Web 的 isModeratorOrAbove）。
  bool get isModeratorOrAbove => this == UserRole.moderator || this == UserRole.superAdmin;
}

/// 审核状态（ReviewStatusEnum）。
enum ReviewStatus {
  pending('pending', '待审核'),
  approved('approved', '审核通过'),
  rejected('rejected', '审核拒绝'),
  needMoreInfo('need_more_info', '需补充资料');

  const ReviewStatus(this.value, this.label);
  final String value;
  final String label;

  static ReviewStatus fromValue(String? v) =>
      ReviewStatus.values.firstWhere((e) => e.value == v, orElse: () => ReviewStatus.pending);
}

/// 账号状态（AccountStatusEnum）。
enum AccountStatus {
  normal('normal', '正常'),
  restricted('restricted', '已限制'),
  banned('banned', '已封禁');

  const AccountStatus(this.value, this.label);
  final String value;
  final String label;

  static AccountStatus fromValue(String? v) =>
      AccountStatus.values.firstWhere((e) => e.value == v, orElse: () => AccountStatus.normal);
}

/// 展示身份（DisplayModeEnum）：真实姓名 / 昵称二选一（不做匿名）。
enum DisplayMode {
  realName('real_name', '真实姓名'),
  nickname('nickname', '昵称');

  const DisplayMode(this.value, this.label);
  final String value;
  final String label;

  static DisplayMode fromValue(String? v) =>
      DisplayMode.values.firstWhere((e) => e.value == v, orElse: () => DisplayMode.realName);
}

/// 联系方式可见范围。
enum ContactVisibility {
  everyone('everyone', '所有人可见'),
  selected('selected', '指定同学可见'),
  onlyMe('only_me', '仅自己可见');

  const ContactVisibility(this.value, this.label);
  final String value;
  final String label;

  static ContactVisibility fromValue(String? v) =>
      ContactVisibility.values.firstWhere((e) => e.value == v, orElse: () => ContactVisibility.onlyMe);
}

/// 活动类型（ACTIVITY_TYPES）。
enum ActivityType {
  gathering('gathering', '聚会报名'),
  voting('voting', '投票'),
  chain('chain', '接龙');

  const ActivityType(this.value, this.label);
  final String value;
  final String label;

  static ActivityType fromValue(String? v) =>
      ActivityType.values.firstWhere((e) => e.value == v, orElse: () => ActivityType.gathering);
}

/// 活动状态。
enum ActivityStatus {
  preparing('preparing', '筹备中'),
  open('open', '报名中'),
  closed('closed', '已截止'),
  finished('finished', '已结束'),
  cancelled('cancelled', '已取消');

  const ActivityStatus(this.value, this.label);
  final String value;
  final String label;

  static ActivityStatus fromValue(String? v) =>
      ActivityStatus.values.firstWhere((e) => e.value == v, orElse: () => ActivityStatus.open);
}

/// 动态分类（POST_CATEGORIES，固定 8 项）。
enum PostCategory {
  life('life', '生活近况'),
  oldPhotos('old_photos', '老照片'),
  reunion('reunion', '同学聚会'),
  teacher('teacher', '老师相关'),
  workCity('work_city', '工作与城市'),
  family('family', '家庭与成长'),
  help('help', '求助与互助'),
  chat('chat', '闲聊');

  const PostCategory(this.value, this.label);
  final String value;
  final String label;

  static PostCategory fromValue(String? v) =>
      PostCategory.values.firstWhere((e) => e.value == v, orElse: () => PostCategory.chat);
}

/// 相册分类（ALBUM_CATEGORIES，固定 6 项）。
enum AlbumCategory {
  campus('campus', '高中校园'),
  graduation('graduation', '毕业照'),
  teacher('teacher', '老师合影'),
  gathering('gathering', '聚会照片'),
  classmateLife('classmate_life', '同学近况'),
  memory('memory', '班级纪念');

  const AlbumCategory(this.value, this.label);
  final String value;
  final String label;

  static AlbumCategory fromValue(String? v) =>
      AlbumCategory.values.firstWhere((e) => e.value == v, orElse: () => AlbumCategory.memory);
}

/// 举报对象类型（ReportTargetType）。
enum ReportTargetType {
  post('post', '动态'),
  comment('comment', '评论'),
  photo('photo', '照片'),
  photoComment('photo_comment', '照片评论'),
  activity('activity', '活动'),
  birthdayWish('birthday_wish', '生日祝福');

  const ReportTargetType(this.value, this.label);
  final String value;
  final String label;

  static ReportTargetType fromValue(String? v) =>
      ReportTargetType.values.firstWhere((e) => e.value == v, orElse: () => ReportTargetType.post);
}

/// 举报理由（REPORT_REASONS，固定 8 项）。
enum ReportReason {
  privacy('privacy', '涉及隐私'),
  falseInfo('false_info', '内容不实'),
  abuse('abuse', '攻击辱骂'),
  ad('ad', '广告推广'),
  fraud('fraud', '诈骗或诱导转账'),
  illegal('illegal', '违法违规'),
  copyright('copyright', '侵犯肖像权或著作权'),
  other('other', '其他原因');

  const ReportReason(this.value, this.label);
  final String value;
  final String label;

  static ReportReason fromValue(String? v) =>
      ReportReason.values.firstWhere((e) => e.value == v, orElse: () => ReportReason.other);
}

/// 系统通知类型（NotificationType）。
enum NotificationType {
  reviewResult('review_result', '审核结果'),
  announcement('announcement', '公告通知'),
  commentReply('comment_reply', '评论回复'),
  activityStatus('activity_status', '活动状态'),
  system('system', '系统通知');

  const NotificationType(this.value, this.label);
  final String value;
  final String label;

  static NotificationType fromValue(String? v) =>
      NotificationType.values.firstWhere((e) => e.value == v, orElse: () => NotificationType.system);
}

/// 公告状态。
enum AnnouncementStatus {
  published('published', '发布'),
  hidden('hidden', '隐藏');

  const AnnouncementStatus(this.value, this.label);
  final String value;
  final String label;

  static AnnouncementStatus fromValue(String? v) =>
      AnnouncementStatus.values.firstWhere((e) => e.value == v, orElse: () => AnnouncementStatus.published);
}
