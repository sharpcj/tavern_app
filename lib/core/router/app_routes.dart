/// 路由路径与名称常量（对齐 Web router/index.ts）。
class AppRoutes {
  AppRoutes._();

  // 公共/游客区
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const communityConvention = '/community-convention';
  static const reviewStatus = '/review-status';

  // 普通用户区（需登录 + 审核通过）
  static const home = '/home';
  static const profileEdit = '/profile/edit';
  static const classmates = '/classmates';
  static const classmateDetail = '/classmates/:accountId';
  static const postCreate = '/posts/create';
  static const postDetail = '/posts/:id';
  static const activities = '/activities';
  static const activityCreate = '/activities/create';
  static const activityDetail = '/activities/:id';
  static const announcements = '/announcements';
  static const announcementCreate = '/announcements/create';
  static const announcementDetail = '/announcements/:id';
  static const albums = '/albums';
  static const albumCreate = '/albums/create';
  static const albumDetail = '/albums/:id';
  static const photoDetail = '/photos/:id';
  static const birthdays = '/birthdays';
  static const notifications = '/notifications';

  // 管理区（需登录 + 审核通过 + 管理权限）
  static const admin = '/admin';
  static const adminUsers = '/admin/users';
  static const adminReview = '/admin/users/review';
  static const adminContents = '/admin/contents';
  static const adminActivities = '/admin/activities';
  static const adminReports = '/admin/reports';
  static const adminAuditLogs = '/admin/audit-logs';

  /// 构造同学详情路径。
  static String classmateOf(String accountId) => '/classmates/$accountId';
  static String postOf(int id) => '/posts/$id';
  static String activityOf(int id) => '/activities/$id';
  static String announcementOf(int id) => '/announcements/$id';
  static String albumOf(int id) => '/albums/$id';
  static String photoOf(int id) => '/photos/$id';
}
