import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 底部 tab 之间切换时的方向感知过渡。
///
/// 记录上一次激活的 tab 序号，构建新页面时按「目标序号 vs 上一次序号」决定滑入方向：
/// - 切到右边的 tab（目标序号更大）：新页面从右向左滑入。
/// - 切到左边的 tab（目标序号更小）：新页面从左向右滑入。
/// - 序号相同（直接进入/刷新）：不滑动，淡入即可。
class TabTransition {
  TabTransition._();

  /// 上一次激活的 tab 序号。首帧默认与首页对齐（0）。
  static int _lastIndex = 0;

  /// 为某条 tab 路由构造方向感知的页面。
  ///
  /// [index] 为该 tab 在底部导航中的序号（动态0/活动1/相册2/生日3）。
  static CustomTransitionPage<void> page({
    required GoRouterState state,
    required Widget child,
    required int index,
  }) {
    final from = _lastIndex;
    _lastIndex = index;
    // +1 表示新页面从右侧进入，-1 表示从左侧进入，0 表示纯淡入。
    final dir = index == from ? 0 : (index > from ? 1 : -1);

    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        if (dir == 0) {
          return FadeTransition(opacity: curved, child: child);
        }
        final begin = Offset(dir.toDouble(), 0);
        return SlideTransition(
          position: Tween<Offset>(begin: begin, end: Offset.zero).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }
}
