import 'package:flutter/material.dart';

/// 应用配色（对齐 Web styles/main.css 与各页 scoped 样式）。
class AppColors {
  AppColors._();

  /// 页面背景：浅灰蓝底。
  static const Color background = Color(0xFFF5F7FB);

  /// 卡片/容器背景：白色。
  static const Color cardBackground = Color(0xFFFFFFFF);

  /// 主文字：深灰。
  static const Color textPrimary = Color(0xFF1F2937);

  /// 次要文字/说明：中灰（muted）。
  static const Color textSecondary = Color(0xFF6B7280);

  /// 更浅辅助文字：时间戳等。
  static const Color textTertiary = Color(0xFF9CA3AF);

  /// 内容文字。
  static const Color textContent = Color(0xFF374151);
  static const Color textContentSoft = Color(0xFF4B5563);

  /// 主色（主按钮/链接）：蓝色。
  static const Color primary = Color(0xFF2563EB);

  /// Element 默认链接蓝。
  static const Color link = Color(0xFF409EFF);

  /// 分隔线/边框：浅灰。
  static const Color border = Color(0xFFE5E7EB);

  /// 管理后台侧栏底色：深色 + 白字。
  static const Color adminSidebar = Color(0xFF1F2937);

  /// 管理后台内容区底色。
  static const Color adminContent = Color(0xFFF9FAFB);

  /// 未读通知高亮底。
  static const Color unreadHighlight = Color(0xFFFFF7ED);

  /// 公告横幅：底 / 边框 / 分隔。
  static const Color bannerBackground = Color(0xFFFFFBEB);
  static const Color bannerBorder = Color(0xFFFBBF24);
  static const Color bannerDivider = Color(0xFFFDE68A);

  /// 选中卡片（生日对象）：边框 / 背景。
  static const Color selectedBorder = Color(0xFF409EFF);
  static const Color selectedBackground = Color(0xFFECF5FF);

  /// 头像占位：背景 / 图标色。
  static const Color avatarPlaceholderBg = Color(0xFFE5E7EB);
  static const Color avatarPlaceholderIcon = Color(0xFF6B7280);

  /// 语义色。
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF6B7280);
}

/// 应用主题。浅色主题，对齐 Web。
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.cardBackground,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: null, // 使用系统默认中文字体（PingFang SC / 系统）。
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cardBackground,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardBackground,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: AppColors.textPrimary),
        bodyMedium: TextStyle(color: AppColors.textContent),
        bodySmall: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }

  /// 卡片阴影（移动端减弱版）。
  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x0F0F172A), // rgba(15,23,42,0.06)
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ];
}
