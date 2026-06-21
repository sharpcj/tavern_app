import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 底部 tab 主壳（TabShell）的路由页面构造。
///
/// 4 条 tab 路由（动态/活动/相册/生日）都渲染同一个 TabShell，并使用**同一个固定
/// page key**，这样 go_router/Navigator 把它们视为同一个页面：切换 URL 时只更新参数、
/// 复用 State，不重建、不堆叠。tab 之间的滑动/翻页动画由 TabShell 内部的 PageView
/// 负责（跟手拖动 + 松手判定），路由层不再叠加页面过渡，故这里用极短淡入即可。
class TabTransition {
  TabTransition._();

  /// 所有 tab 路由共用的 page key——保证 State 复用、避免重复入栈。
  static const _sharedKey = ValueKey<String>('tab-shell-page');

  static CustomTransitionPage<void> shellPage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: _sharedKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 120),
      reverseTransitionDuration: const Duration(milliseconds: 120),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
