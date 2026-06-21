import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_notifier.dart';

/// 管理后台区布局（对齐 Web AdminLayout）。
///
/// 提供唯一的导航壳：桌面侧栏 / 手机顶部 tabs，并由本壳统一提供 Scaffold
/// 与内容区安全区。子页面只返回纯内容（不要再套 Scaffold / AppBar），
/// 否则会与本壳的导航条叠成双栏。
class AdminLayout extends ConsumerWidget {
  const AdminLayout({super.key, required this.child});
  final Widget child;

  static const _menuItems = <({String path, String label})>[
    (path: AppRoutes.adminUsers, label: '用户管理'),
    (path: AppRoutes.adminReview, label: '用户审核'),
    (path: AppRoutes.adminContents, label: '内容管理'),
    (path: AppRoutes.adminActivities, label: '活动管理'),
    (path: AppRoutes.adminReports, label: '举报处理'),
    (path: AppRoutes.adminAuditLogs, label: '操作日志'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).role;
    final isSuperAdmin = role == 'super_admin';
    final isModeratorOrAbove = ref.watch(authProvider).isModeratorOrAbove;
    if (!isModeratorOrAbove) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go(AppRoutes.home));
      return const SizedBox.shrink();
    }
    final items = _menuItems.where((m) {
      final p = m.path;
      if (p == AppRoutes.adminUsers || p == AppRoutes.adminReview || p == AppRoutes.adminAuditLogs) {
        return isSuperAdmin;
      }
      return true;
    }).toList();

    return LayoutBuilder(builder: (ctx, constraints) {
      final isWide = constraints.maxWidth > 768;
      return Scaffold(body: isWide ? _DesktopSide(items, child: child) : _MobileTabs(items, child: child));
    });
  }
}

class _DesktopSide extends StatelessWidget {
  const _DesktopSide(this.items, {required this.child});
  final List<({String path, String label})> items;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 200,
          child: Container(
            color: AppColors.adminSidebar,
            child: SafeArea(
              child: Column(children: [
                const Padding(padding: EdgeInsets.all(16), child: Text('管理后台', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white))),
                ...items.map((m) => _SideItem(m.path, m.label)),
                const Spacer(),
                Padding(padding: const EdgeInsets.all(16), child: TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('← 返回前台', style: TextStyle(color: Colors.white70)))),
              ]),
            ),
          ),
        ),
        Expanded(child: SafeArea(left: false, child: child)),
      ]);
}

class _SideItem extends StatelessWidget {
  const _SideItem(this.path, this.label);
  final String path;
  final String label;

  @override
  Widget build(BuildContext context) {
    final current = GoRouterState.of(context).uri.toString();
    final active = current == path || current.startsWith('$path/');
    return GestureDetector(
      onTap: () => context.go(path),
      child: Container(
        width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: active ? Colors.white.withValues(alpha: 0.1) : Colors.transparent,
        child: Text(label, style: TextStyle(color: active ? Colors.white : Colors.white60)),
      ),
    );
  }
}

class _MobileTabs extends StatelessWidget {
  const _MobileTabs(this.items, {required this.child});
  final List<({String path, String label})> items;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(children: [
        SafeArea(
          bottom: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.border))),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                TextButton(onPressed: () => context.go(AppRoutes.home), child: const Text('← 前台', style: TextStyle(fontSize: 13))),
                ...items.map((m) => TextButton(onPressed: () => context.go(m.path), child: Text(m.label, style: const TextStyle(fontSize: 13)))),
              ]),
            ),
          ),
        ),
        Expanded(child: SafeArea(top: false, child: child)),
      ]);
}
