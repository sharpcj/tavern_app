import 'package:intl/intl.dart';

/// 时间格式化工具（对齐 Web 的 zh-CN 短格式）。
class TimeFormat {
  TimeFormat._();

  /// 列表/详情短格式：`6月20日 14:30`（对齐 Web month:'short', day, hour, minute）。
  static String short(String? iso) {
    final dt = _parse(iso);
    if (dt == null) return '';
    return DateFormat('M月d日 HH:mm', 'zh_CN').format(dt.toLocal());
  }

  /// 完整格式（通知中心、操作日志用）：`2026/6/20 14:30:00`。
  static String full(String? iso) {
    final dt = _parse(iso);
    if (dt == null) return '';
    return DateFormat('yyyy/M/d HH:mm:ss', 'zh_CN').format(dt.toLocal());
  }

  static DateTime? _parse(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }
}

/// 文本截断（超出加省略号）。
String truncateText(String text, int max) =>
    text.length > max ? '${text.substring(0, max)}...' : text;
