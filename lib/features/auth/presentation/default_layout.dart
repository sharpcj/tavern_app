import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/realtime/realtime_event.dart';
import '../../../core/realtime/realtime_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../auth/application/auth_notifier.dart';
import '../../notifications/application/notifications_providers.dart';

/// 普通用户区全局导航布局（对齐 Web DefaultLayout）。
///
/// 底部导航：动态 / 活动 / 相册 / 生日 / 我的。
/// 「我的」页：通讯录、公告、通知(未读角标)、个人资料、管理后台(moderator+)、退出登录。
/// 子页面自行管理 AppBar，本布局仅提供底部导航栏。
class DefaultLayout extends ConsumerStatefulWidget {
  const DefaultLayout({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<DefaultLayout> createState() => _DefaultLayoutState();
}

class _DefaultLayoutState extends ConsumerState<DefaultLayout> {
  int _tabIndex = 0;
  int _unreadCount = 0;
  String? _avatarUrl;
  ProviderSubscription<AsyncValue<RealtimeEvent>>? _sub;

  static const _tabs = <({String label, IconData icon, IconData activeIcon, String path})>[
    (label: '动态', icon: Icons.forum_outlined, activeIcon: Icons.forum, path: AppRoutes.home),
    (label: '活动', icon: Icons.event_outlined, activeIcon: Icons.event, path: AppRoutes.activities),
    (label: '相册', icon: Icons.photo_library_outlined, activeIcon: Icons.photo_library, path: AppRoutes.albums),
    (label: '生日', icon: Icons.cake_outlined, activeIcon: Icons.cake, path: AppRoutes.birthdays),
    (label: '我的', icon: Icons.person_outline, activeIcon: Icons.person, path: '/me'),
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTabFromRoute();
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }

  void _syncTabFromRoute() {
    final loc = GoRouterState.of(context).uri.toString();
    for (var i = 0; i < _tabs.length; i++) {
      if (loc == _tabs[i].path || loc.startsWith('${_tabs[i].path}/') || loc.startsWith('${_tabs[i].path}?')) {
        _tabIndex = i;
        return;
      }
    }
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

  void _onTabChanged(int index) {
    if (index == 4) {
      _showMeSheet();
      return;
    }
    setState(() => _tabIndex = index);
    context.go(_tabs[index].path);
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
              if (isMod) _meItem(Icons.admin_panel_settings_outlined, '管理后台', () { Navigator.pop(context); context.go(AppRoutes.adminUsers); }),
              const Divider(height: 1),
              _meItem(Icons.logout, '退出登录', () async {
                Navigator.pop(context);
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go(AppRoutes.login);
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

  @override
  Widget build(BuildContext context) {
    final isMeTab = _tabIndex == 4;

    return Scaffold(
      body: isMeTab ? _mePage() : widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _onTabChanged,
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

  Widget _mePage() {
    final auth = ref.watch(authProvider);
    final isMod = auth.isModeratorOrAbove;
    return Scaffold(
      appBar: AppBar(title: const Text('我的'), actions: [
        Stack(children: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.push(AppRoutes.notifications)),
          if (_unreadCount > 0)
            Positioned(right: 6, top: 6, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle), child: Text('${_unreadCount > 99 ? '99+' : _unreadCount}', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)))),
        ]),
      ]),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(children: [
              UserAvatar(src: _avatarUrl, size: 56),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(auth.currentUser?.realName ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                if (auth.currentUser?.nickname.isNotEmpty == true)
                  Text(auth.currentUser!.nickname, style: const TextStyle(color: AppColors.textSecondary)),
              ])),
            ]),
          ),
          const Divider(height: 1),
          _meItem(Icons.people_outline, '通讯录', () => context.push(AppRoutes.classmates)),
          _meItem(Icons.campaign_outlined, '公告', () => context.push(AppRoutes.announcements)),
          _meItem(Icons.notifications_outlined, '系统通知', () { context.push(AppRoutes.notifications); _loadUnread(); }, badge: _unreadCount),
          _meItem(Icons.edit_outlined, '编辑个人资料', () => context.push(AppRoutes.profileEdit)),
          if (isMod) _meItem(Icons.admin_panel_settings_outlined, '管理后台', () => context.go(AppRoutes.adminUsers)),
          const Divider(height: 1),
          _meItem(Icons.logout, '退出登录', () async {
            await ref.read(authProvider.notifier).logout();
            if (context.mounted) context.go(AppRoutes.login);
          }, color: AppColors.danger),
        ],
      ),
    );
  }
}
