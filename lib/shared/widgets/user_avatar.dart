import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 圆形头像组件（对齐 Web UserAvatar）。
///
/// 无 src 时显示灰底人形占位（背景 #E5E7EB，图标色 #6B7280）。
/// 缓存以"接口返回的完整 URL"为 key（签名 URL 时效性由 cached_network_image 处理）。
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.src, this.size = 40});

  final String? src;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasSrc = src != null && src!.isNotEmpty;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: hasSrc
            ? CachedNetworkImage(
                imageUrl: src!,
                fit: BoxFit.cover,
                placeholder: (_, __) => _placeholder(),
                errorWidget: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.avatarPlaceholderBg,
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: size * 0.6,
        color: AppColors.avatarPlaceholderIcon,
      ),
    );
  }
}
