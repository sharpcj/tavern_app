import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 占位页面：用于 M1 阶段尚未实现的路由，保证路由表完整可编译。
/// 后续里程碑用真实页面替换。
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title, this.showAppBar = true});

  final String title;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showAppBar ? AppBar(title: Text(title)) : null,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.construction, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              '$title（待实现）',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
