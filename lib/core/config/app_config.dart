/// 应用全局配置。
///
/// Base URL 必须可配置（编译期 --dart-define 或运行期配置），不得硬编码 localhost。
/// Web 端默认用 `当前域名:8000/api`，移动端没有"当前域名"概念，必须显式配置。
///
/// 业务接口统一在 base 之上拼 `/v1/...`；管理后台接口拼 `/admin/...`（注意：admin 不带 v1）。
class AppConfig {
  AppConfig._();

  /// API Base URL（已含 `/api` 后缀，不含 `/v1`）。
  ///
  /// 配置优先级：运行时传入的 `--dart-define`/`--dart-define-from-file` > 此默认值。
  /// - 本地真机/模拟器调试：用 `--dart-define-from-file=config/dev.json` 传入本机地址，
  ///   该文件已被 git 忽略，不进仓库（参考 config/dev.example.json）。
  /// - 此处默认值取 Android 模拟器回环地址，仅作兜底；生产由 CI/打包时用 --dart-define 覆盖为正式域名。
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  /// 网络请求默认超时（毫秒），对齐 Web axios 的 10s。
  static const int connectTimeoutMs = 10000;
  static const int receiveTimeoutMs = 10000;

  /// 上传接口放宽的超时（毫秒）。
  static const int uploadTimeoutMs = 60000;

  /// 实时刷新轮询间隔（毫秒）。Web 原值 3000，移动端放宽到 5000，避免触发限流。
  static const int realtimePollIntervalMs = 5000;

  /// 列表默认分页大小。
  static const int defaultPageSize = 20;

  /// 聚合场景分页大小（公告横幅、生日祝福、举报列表等）。
  static const int largePageSize = 50;

  /// 开屏页班级标题（可配置，默认与 Web 一致）。
  static const String splashTitle = String.fromEnvironment(
    'SPLASH_TITLE',
    defaultValue: '松滋一中2010届高三4班社区',
  );

  /// 开屏标题分行展示：按语义拆成多行，避免在小屏上从中间随意断行。
  ///
  /// 默认「松滋一中2010届」「高三4班社区」各占一行；若 SPLASH_TITLE 被自定义覆盖，
  /// 则整串作为一行展示（不再套用默认分行）。
  static List<String> get splashTitleLines {
    const defaultTitle = '松滋一中2010届高三4班社区';
    if (splashTitle == defaultTitle) {
      return const ['松滋一中2010届', '高三4班社区'];
    }
    return [splashTitle];
  }

  /// 开屏副标题。
  static const String splashSubtitle = '同窗岁月 · 青春再续';
}
