# 高三4班社区 · 移动端

「松滋一中2010届高三4班社区」的 Flutter 移动客户端，与同名 Web 前端共用一套后端 REST API，面向同班同学的内部社区，全站需登录且通过身份审核后才能访问。

后端为独立的 Django 项目（不在本仓库内），接口契约以 `docs/api/openapi.yaml` 为准。

## 主要功能

- 账号与身份审核：注册、登录、审核状态、社区公约
- 个人资料与同学通讯录（联系方式按可见性受控展示）
- 首页动态与评论
- 活动：聚会报名、投票、接龙（一律实名）
- 公告与置顶
- 相册、照片与照片评论
- 生日祝福
- 系统通知中心
- 内容举报
- 管理后台：用户 / 审核 / 内容 / 活动 / 举报 / 操作日志（按角色区分可见模块）
- 开屏页：复刻 Web 的渐变动画与入场音频，每次冷启动展示，可点击跳过

## 技术栈

| 方向 | 选型 |
| --- | --- |
| 框架 | Flutter 3.x / Dart 3（SDK 约束 `^3.12.2`） |
| 状态管理 | Riverpod（`flutter_riverpod` + `riverpod_generator`） |
| 路由 | go_router |
| 网络 | dio |
| 数据模型 | freezed + json_serializable |
| 本地缓存 | drift（SQLite），敏感字段 AES-256 加密落库 |
| 安全存储 | flutter_secure_storage（JWT 等凭据） |
| 图片 | cached_network_image / image_picker |
| 音频 | just_audio（开屏入场音乐） |
| 国际化与格式化 | intl |

## 目录结构

按 feature-first 分层，每个业务模块内部再分 `data / application / presentation` 三层。

```
lib/
├─ main.dart                # 入口：本地鉴权恢复 + 异步刷新用户态
├─ core/                    # 跨模块基础设施
│  ├─ config/               # 全局配置（API 地址、超时、分页、开屏文案等）
│  ├─ router/               # go_router 路由表与守卫
│  ├─ storage/              # token / 偏好存储
│  └─ cache/                # drift 缓存层 + 字段级 AES 加密
└─ features/                # 各业务模块
   ├─ auth/                 # 注册 / 登录 / 审核状态 / 开屏
   ├─ profile/              # 个人资料 / 同学通讯录
   ├─ posts/                # 动态与评论
   ├─ activities/           # 活动报名 / 投票 / 接龙
   ├─ announcements/        # 公告与置顶
   ├─ albums/               # 相册 / 照片 / 照片评论
   ├─ birthdays/            # 生日祝福
   ├─ notifications/        # 系统通知
   └─ admin/                # 管理后台
```

需求与设计文档集中在 `docs/`：`docs/mobile/` 是按模块拆分的移动端需求（每模块一页），`docs/api/openapi.yaml` 是后端接口契约，二者配合即可开发。

## 本地运行

### 前置

- Flutter SDK 3.x（含 Dart 3，SDK 约束见 `pubspec.yaml`）
- 一台可运行的后端服务（地址形如 `http://<host>:8000/api`）

### 步骤

1. 拉依赖：

   ```bash
   flutter pub get
   ```

2. 准备本地配置。复制模板并改成你自己的后端地址：

   ```bash
   cp config/dev.example.json config/dev.json
   ```

   `config/dev.json` 已被 git 忽略，不会进仓库。`API_BASE_URL` 必须带 `/api` 后缀：

   - Android 模拟器：`http://10.0.2.2:8000/api`
   - iOS 模拟器：`http://127.0.0.1:8000/api`
   - 真机：电脑所在局域网 IP，例如 `http://192.168.1.10:8000/api`

3. 运行（通过 `--dart-define-from-file` 注入配置）：

   ```bash
   flutter run --dart-define-from-file=config/dev.json
   ```

   在 Android Studio / PyCharm 中调试：Run > Edit Configurations > Additional run args 填 `--dart-define-from-file=config/dev.json`。

### 代码生成

freezed、json_serializable、riverpod、drift 都依赖代码生成。改动相关注解后执行：

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 打包

```bash
flutter build apk        # Android
flutter build ios        # iOS（需 macOS + Xcode）
```

正式打包时用 `--dart-define` 覆盖 `API_BASE_URL` 等配置为生产值。

## 配置项

全局配置集中在 `lib/core/config/app_config.dart`，可通过编译期 `--dart-define` 覆盖：

| 配置 | 说明 | 默认值 |
| --- | --- | --- |
| `API_BASE_URL` | 后端地址，含 `/api` 后缀 | `http://10.0.2.2:8000/api`（仅兜底） |
| `SPLASH_TITLE` | 开屏标题文案 | 松滋一中2010届高三4班社区 |

其余如超时、分页大小、实时刷新轮询间隔等也在该文件中定义。

## 几条约定

- 全站登录访问，未通过身份审核不得访问任何内部内容。
- 联系方式默认不公开，严格按后端返回的可见性展示，返回 null 即「未公开」。
- 生日只展示月份，不出现年份与具体日期。
- 动态 / 评论 / 照片说明 / 生日祝福为「真实姓名 / 昵称」二选一展示，不做匿名；后台始终保留真实作者。
- 不实现私信、群聊等点对点聊天，通知中心仅承载系统通知。
- JWT 等凭据存安全存储，不写日志；权限以后端为准，客户端隐藏入口仅为体验优化。
- 实时刷新第一版采用前台自适应短轮询（默认 5 秒，切后台暂停，回前台补拉一次），SSE 长连接为后续可选升级。
