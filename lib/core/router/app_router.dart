import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_notifier.dart';
import '../../features/activities/presentation/activity_create_page.dart';
import '../../features/activities/presentation/activity_detail_page.dart';
import '../../features/activities/presentation/activity_list_page.dart';
import '../../features/admin/presentation/admin_activities_page.dart';
import '../../features/admin/presentation/admin_audit_logs_page.dart';
import '../../features/admin/presentation/admin_contents_page.dart';
import '../../features/admin/presentation/admin_layout.dart';
import '../../features/admin/presentation/admin_reports_page.dart';
import '../../features/admin/presentation/admin_review_page.dart';
import '../../features/admin/presentation/admin_users_page.dart';
import '../../features/albums/presentation/album_create_page.dart';
import '../../features/albums/presentation/album_detail_page.dart';
import '../../features/albums/presentation/album_list_page.dart';
import '../../features/albums/presentation/photo_detail_page.dart';
import '../../features/announcements/presentation/announcement_create_page.dart';
import '../../features/announcements/presentation/announcement_detail_page.dart';
import '../../features/announcements/presentation/announcement_list_page.dart';
import '../../features/auth/presentation/community_convention_page.dart';
import '../../features/auth/presentation/default_layout.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/auth/presentation/review_status_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/birthdays/presentation/birthday_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/posts/presentation/post_create_page.dart';
import '../../features/posts/presentation/post_detail_page.dart';
import '../../features/posts/presentation/post_list_page.dart';
import '../../features/profile/presentation/classmate_detail_page.dart';
import '../../features/profile/presentation/classmate_list_page.dart';
import '../../features/profile/presentation/profile_edit_page.dart';
import '../../shared/widgets/placeholder_page.dart';
import 'app_routes.dart';
import 'tab_transition.dart';

/// 把 Riverpod 的 auth 状态变化转成 Listenable，驱动 go_router 重新评估守卫。
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(this._ref) {
    _sub = _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
  late final ProviderSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

/// 仅游客可访问。
const _guestOnlyPaths = <String>[AppRoutes.login, AppRoutes.register];

/// 无需登录。
const _publicPaths = <String>[
  AppRoutes.splash,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.communityConvention,
];

bool _requiresModerator(String location) {
  if (location == AppRoutes.announcementCreate) return true;
  if (location.startsWith('/admin')) return true;
  return false;
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      final isAuthenticated = auth.isAuthenticated;
      final user = auth.currentUser;
      final approvedAndNormal = auth.canAccessInternal;

      final isPublic = _publicPaths.contains(loc);
      final isGuestOnly = _guestOnlyPaths.contains(loc);

      // 规则 1：仅游客页且已登录 → approved+normal 去 home，否则去 review-status。
      if (isGuestOnly && isAuthenticated) {
        return approvedAndNormal ? AppRoutes.home : AppRoutes.reviewStatus;
      }

      // 规则 2：无需登录页放行（splash/convention 等）。
      if (isPublic) return null;

      // review-status 页本身：需登录即可停留。
      if (loc == AppRoutes.reviewStatus) {
        if (!isAuthenticated) {
          return '${AppRoutes.login}?redirect=${Uri.encodeComponent(loc)}';
        }
        return null;
      }

      // 规则 3：未登录 → login，带 redirect。
      if (!isAuthenticated) {
        return '${AppRoutes.login}?redirect=${Uri.encodeComponent(loc)}';
      }

      // 已登录但用户尚未加载：放行，待加载完成后 refreshListenable 会重新评估。
      if (user == null) return null;

      // 规则 4：banned 强制停审核状态页。
      if (auth.isAccountBanned) {
        return loc == AppRoutes.reviewStatus ? null : AppRoutes.reviewStatus;
      }

      // 规则 5：未审核通过强制停审核状态页。
      if (!auth.isReviewApproved) {
        return loc == AppRoutes.reviewStatus ? null : AppRoutes.reviewStatus;
      }

      // 规则 6：restricted 退回审核状态页。
      if (auth.isAccountRestricted) {
        return loc == AppRoutes.reviewStatus ? null : AppRoutes.reviewStatus;
      }

      // 规则 7：需管理权限但非 moderator+ → home。
      if (_requiresModerator(loc) && !auth.isModeratorOrAbove) {
        return AppRoutes.home;
      }

      // 规则 8：其余放行（含 _requiresApproved 的页面，此时已 approved+normal）。
      return null;
    },
    routes: [
      // 公共/游客
      GoRoute(path: AppRoutes.splash, name: 'splash', builder: (c, s) => const SplashPage()),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (c, s) => LoginPage(redirect: s.uri.queryParameters['redirect']),
      ),
      GoRoute(path: AppRoutes.register, name: 'register', builder: (c, s) => const RegisterPage()),
      GoRoute(path: AppRoutes.communityConvention, name: 'community-convention', builder: (c, s) => const CommunityConventionPage()),
      GoRoute(path: AppRoutes.reviewStatus, name: 'review-status', builder: (c, s) => const ReviewStatusPage()),

      // 普通用户区（DefaultLayout 提供底部导航 + 顶栏 + 抽屉菜单）
      GoRoute(path: AppRoutes.home, name: 'home', pageBuilder: (c, s) => TabTransition.page(state: s, index: 0, child: const DefaultLayout(child: PostListPage()))),
      GoRoute(path: AppRoutes.profileEdit, name: 'profile-edit', builder: (c, s) => const DefaultLayout(child: ProfileEditPage())),
      GoRoute(path: AppRoutes.classmates, name: 'classmate-list', builder: (c, s) => const DefaultLayout(child: ClassmateListPage())),
      GoRoute(
        path: AppRoutes.classmateDetail,
        name: 'classmate-detail',
        builder: (c, s) => DefaultLayout(child: ClassmateDetailPage(accountId: s.pathParameters['accountId'] ?? '')),
      ),
      GoRoute(path: AppRoutes.postCreate, name: 'post-create', builder: (c, s) => const DefaultLayout(child: PostCreatePage())),
      GoRoute(
        path: AppRoutes.postDetail,
        name: 'post-detail',
        builder: (c, s) => DefaultLayout(child: PostDetailPage(postId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
      ),
      GoRoute(path: AppRoutes.activities, name: 'activity-list', pageBuilder: (c, s) => TabTransition.page(state: s, index: 1, child: const DefaultLayout(child: ActivityListPage()))),
      GoRoute(path: AppRoutes.activityCreate, name: 'activity-create', builder: (c, s) => const DefaultLayout(child: ActivityCreatePage())),
      GoRoute(
        path: AppRoutes.activityDetail,
        name: 'activity-detail',
        builder: (c, s) => DefaultLayout(child: ActivityDetailPage(activityId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
      ),
      GoRoute(path: AppRoutes.announcements, name: 'announcement-list', builder: (c, s) => const DefaultLayout(child: AnnouncementListPage())),
      GoRoute(path: AppRoutes.announcementCreate, name: 'announcement-create', builder: (c, s) => const DefaultLayout(child: AnnouncementCreatePage())),
      GoRoute(
        path: AppRoutes.announcementDetail,
        name: 'announcement-detail',
        builder: (c, s) => DefaultLayout(child: AnnouncementDetailPage(announcementId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
      ),
      GoRoute(path: AppRoutes.albums, name: 'album-list', pageBuilder: (c, s) => TabTransition.page(state: s, index: 2, child: const DefaultLayout(child: AlbumListPage()))),
      GoRoute(path: AppRoutes.albumCreate, name: 'album-create', builder: (c, s) => const DefaultLayout(child: AlbumCreatePage())),
      GoRoute(
        path: AppRoutes.albumDetail,
        name: 'album-detail',
        builder: (c, s) => DefaultLayout(child: AlbumDetailPage(albumId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
      ),
      GoRoute(
        path: AppRoutes.photoDetail,
        name: 'photo-detail',
        builder: (c, s) => DefaultLayout(child: PhotoDetailPage(photoId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0)),
      ),
      GoRoute(path: AppRoutes.birthdays, name: 'birthdays', pageBuilder: (c, s) => TabTransition.page(state: s, index: 3, child: const DefaultLayout(child: BirthdayPage()))),
      GoRoute(path: AppRoutes.notifications, name: 'notifications', builder: (c, s) => const DefaultLayout(child: NotificationsPage())),

      // 管理区
      GoRoute(
        path: AppRoutes.admin,
        name: 'admin',
        redirect: (c, s) {
          // 用户管理/审核/操作日志仅超级管理员可见；普通管理会员落到“内容管理”，
          // 否则会停在 tab 条里根本没有、且无权访问的“用户管理”页，导致页面错乱。
          final isSuperAdmin = ref.read(authProvider).role == 'super_admin';
          return isSuperAdmin ? AppRoutes.adminUsers : AppRoutes.adminContents;
        },
      ),
      GoRoute(
        path: AppRoutes.adminUsers,
        name: 'admin-users',
        builder: (c, s) => const AdminLayout(child: AdminUsersPage()),
      ),
      GoRoute(
        path: AppRoutes.adminReview,
        name: 'admin-review',
        builder: (c, s) => const AdminLayout(child: AdminReviewPage()),
      ),
      GoRoute(
        path: AppRoutes.adminContents,
        name: 'admin-contents',
        builder: (c, s) => const AdminLayout(child: AdminContentsPage()),
      ),
      GoRoute(
        path: AppRoutes.adminActivities,
        name: 'admin-activities',
        builder: (c, s) => const AdminLayout(child: AdminActivitiesPage()),
      ),
      GoRoute(
        path: AppRoutes.adminReports,
        name: 'admin-reports',
        builder: (c, s) => const AdminLayout(child: AdminReportsPage()),
      ),
      GoRoute(
        path: AppRoutes.adminAuditLogs,
        name: 'admin-audit-logs',
        builder: (c, s) => const AdminLayout(child: AdminAuditLogsPage()),
      ),
    ],
    errorBuilder: (c, s) => const PlaceholderPage(title: '页面不存在'),
  );
});
