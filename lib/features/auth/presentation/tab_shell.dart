import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../activities/presentation/activity_list_page.dart';
import '../../albums/presentation/album_list_page.dart';
import '../../auth/application/auth_notifier.dart';
import '../../birthdays/presentation/birthday_page.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../posts/presentation/post_list_page.dart';

/// 底部导航主壳（动态/活动/相册/生日 + 我的）。
///
/// 前 4 个 tab 用 [PageView] 承载，支持跟手左右滑动切换：滑动时页面跟手移动，
/// 松手后由 PageView 物理引擎按滑动距离/速度判定翻页或回弹，与底部导航双向联动。
/// 第 5 个「我的」是底部弹层，不参与 PageView。
///
/// 4 条 tab 路由（home/activities/albums/birthdays）都渲染本壳，仅 [initialIndex] 不同；
/// 滑动或点击切换时通过 `context.go` 同步 URL，保持每个 tab 的独立路由。
class TabShell extends ConsumerStatefulWidget {
  const TabShell({super.key, required this.initialIndex});

  /// 进入时定位到的 tab 序号（0 动态 / 1 活动 / 2 相册 / 3 生日）。
  final int initialIndex;

  @override
  ConsumerState<TabShell> createState() => _TabShellState();
}

class _TabShellState extends ConsumerState<TabShell> {
  late int _tabIndex = widget.initialIndex;
  late final PageController _pageController = PageController(initialPage: widget.initialIndex);
  int _unreadCount = 0;
  String? _avatarUrl;
  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  /// 由「点击底部 tab → animateToPage」触发的滚动，期间忽略 onPageChanged 的 URL 同步，避免回环。
  bool _animatingByTap = false;

  static const _tabs = <({String label, IconData icon, IconData activeIcon, String path})>[
    (label: '动态', icon: Icons.forum_outlined, activeIcon: Icons.forum, path: AppRoutes.home),
    (label: '活动', icon: Icons.event_outlined, activeIcon: Icons.event, path: AppRoutes.activities),
    (label: '相册', icon: Icons.photo_library_outlined, activeIcon: Icons.photo_library, path: AppRoutes.albums),
    (label: '生日', icon: Icons.cake_outlined, activeIcon: Icons.cake, path: AppRoutes.birthdays),
    (label: '我的', icon: Icons.person_outline, activeIcon: Icons.person, path: '/me'),
  ];

  /// PageView 承载的前 4 个 tab 页面（与 _tabs 前 4 项一一对应）。
  static const _pages = <Widget>[
    PostListPage(),
    ActivityListPage(),
    AlbumListPage(),
    BirthdayPage(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUnread();
    _loadAvatar();
    _sub = ref.listenManual(realtimeEventStreamProvider, (prev, next) {
      final ev = next.value;
      if (ev == null) return;
      if (ev.typeEnum == RealtimeEventType.notificationCreated ||
          ev.typeEnum == RealtimeEventType.notificationRead) {
        _loadUnread();
      }
    });
  }

  @override
  void didUpdateWidget(covariant TabShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 外部路由变化（如深层页点底部 tab 跳回某个 tab 路由）时，把 PageView 对齐到目标页。
    if (widget.initialIndex != _tabIndex && widget.initialIndex >= 0 && widget.initialIndex < _pages.length) {
      _goToPage(widget.initialIndex, updateUrl: false);
    }
  }

  @override
  void dispose() {
    _sub?.close();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadUnread() async {
    try {
      final res = await ref.read(notificationsRepositoryProvider).fetchList();
      if (mounted) setState(() => _unreadCount = res.unreadCount);
    } catch (_) {}
  }

  Future<void> _loadAvatar() async {
    try {
      final dio = ref.read(dioClientProvider).dio;
      final resp = await dio.get<Map<String, dynamic>>('/v1/me/profile/');
      if (mounted) setState(() => _avatarUrl = resp.data?['avatar_url'] as String?);
    } catch (_) {}
  }

  /// 底部 tab 点击。
  void _onTabTapped(int index) {
    if (index == 4) {
      _showMeSheet();
      return;
    }
    if (index == _tabIndex) return;
    _goToPage(index, updateUrl: true);
  }

  /// 切到指定 PageView 页，并联动底部高亮（可选同步 URL）。
  void _goToPage(int index, {required bool updateUrl}) {
    setState(() => _tabIndex = index);
    _animatingByTap = true;
    _pageController
        .animateToPage(index, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic)
        .whenComplete(() => _animatingByTap = false);
    if (updateUrl) context.go(_tabs[index].path);
  }

  /// 跟手滑动落定到新页：同步底部高亮与 URL（点击触发的滚动不在此处理 URL）。
  void _onPageChanged(int index) {
    if (_animatingByTap) {
      if (index != _tabIndex) setState(() => _tabIndex = index);
      return;
    }
    if (index == _tabIndex) return;
    setState(() => _tabIndex = index);
    context.go(_tabs[index].path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const ClampingScrollPhysics(),
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _onTabTapped,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (var i = 0; i < _tabs.length; i++)
            NavigationDestination(
              icon: Icon(_tabs[i].icon),
              selectedIcon: Icon(_tabs[i].activeIcon),
              label: _tabs[i].label,
            ),
        ],
      ),
    );
  }

  void _showMeSheet() {
    final auth = ref.read(authProvider);
    final isMod = auth.isModeratorOrAbove;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(children: [
                  UserAvatar(src: _avatarUrl, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(auth.currentUser?.realName ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      if (auth.currentUser?.nickname.isNotEmpty == true)
                        Text(auth.currentUser!.nickname, style: const TextStyle(color: AppColors.textSecondary)),
                    ]),
                  ),
                ]),
              ),
              const Divider(height: 1),
              _meItem(Icons.people_outline, '通讯录', () { Navigator.pop(context); context.push(AppRoutes.classmates); }),
              _meItem(Icons.campaign_outlined, '公告', () { Navigator.pop(context); context.push(AppRoutes.announcements); }),
              _meItem(Icons.notifications_outlined, '系统通知', () { Navigator.pop(context); context.push(AppRoutes.notifications); }, badge: _unreadCount),
              _meItem(Icons.edit_outlined, '编辑个人资料', () { Navigator.pop(context); context.push(AppRoutes.profileEdit); }),
              if (isMod) _meItem(Icons.admin_panel_settings_outlined, '管理后台', () { Navigator.pop(context); context.go(AppRoutes.admin); }),
              const Divider(height: 1),
              _meItem(Icons.logout, '退出登录', () async {
                Navigator.pop(context);
                await ref.read(authProvider.notifier).logout();
                if (mounted) context.go(AppRoutes.login);
              }, color: AppColors.danger),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meItem(IconData icon, String label, VoidCallback onTap, {int badge = 0, Color? color}) {
    return ListTile(
      leading: badge > 0
          ? Badge(label: Text('$badge'), child: Icon(icon, color: color ?? AppColors.textPrimary))
          : Icon(icon, color: color ?? AppColors.textPrimary),
      title: Text(label, style: TextStyle(color: color ?? AppColors.textPrimary)),
      onTap: onTap,
    );
  }
}
