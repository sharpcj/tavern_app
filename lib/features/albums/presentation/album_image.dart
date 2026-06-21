import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// 相册照片图片组件（统一封装磁盘缓存 + 占位/错误态）。
///
/// 与头像一致使用 [CachedNetworkImage]：图片字节落地磁盘，二次进入 / 弱网可直接出图。
/// 缓存以「接口返回的完整 URL」为 key（签名 URL 的时效性由库自身处理）。
class AlbumImage extends StatelessWidget {
  const AlbumImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholderIcon = Icons.photo_outlined,
    this.errorIcon = Icons.broken_image_outlined,
  });

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData placeholderIcon;
  final IconData errorIcon;

  bool get _hasUrl => url != null && url!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!_hasUrl) return _box(errorIcon);
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      width: width,
      height: height,
      placeholder: (_, __) => _box(placeholderIcon),
      errorWidget: (_, __, ___) => _box(errorIcon),
    );
  }

  Widget _box(IconData icon) => Container(
        width: width,
        height: height,
        color: const Color(0xFFF3F4F6),
        alignment: Alignment.center,
        child: Icon(icon, color: AppColors.textTertiary),
      );
}
