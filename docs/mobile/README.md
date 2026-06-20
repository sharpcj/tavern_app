文章标题：高中同班同学社区移动端（Flutter）开发需求文档 · 总索引

# 一、文档结构说明

本目录把移动端开发需求拆成按模块组织的子文档，每个模块一页，便于 AI 编码时按需加载、逐模块开发。所有子文档均基于对 Web 前端代码（`frontend/src/`）的逐页阅读整理，与 Web 行为保持一致，不臆造、不变更逻辑。

AI 开发时应同时使用：

- 本目录下的模块子文档：定义"做什么、怎么交互、什么规则、对应哪个接口"。
- `docs/api/openapi.yaml`：后端 REST API 完整契约（路径、方法、请求体、响应结构、认证）。字段名/类型/可空性以此为准。
- `docs/mobile-app-flutter-requirements.md`：早期生成的总览版需求文档（与本目录内容一致，可作为整体背景参考）。

遇到冲突时，权威性顺序：`docs/classmate-community-whitepaper.md`（产品总纲）> `AGENTS.md`（工程约束）> `docs/api/openapi.yaml`（接口契约）> 本目录子文档 > 总览版文档。

# 二、模块清单

按建议开发顺序排列：

| 文件 | 模块 | 对应 Web 页面/代码 |
| --- | --- | --- |
| `00-foundation.md` | 通用基础：技术栈、网络/JWT、主题、路由守卫、实时刷新、共享组件 | client.ts、stores/auth.ts、router/index.ts、layouts/*、styles/main.css、composables/useRealtimeEvents.ts、components/* |
| `01-auth.md` | 账号与身份审核：注册、登录、审核状态、社区公约 | RegisterPage、LoginPage、ReviewStatusPage、CommunityConventionPage、api/auth.ts |
| `02-profile-classmates.md` | 个人资料与同学通讯录 | ProfileEditPage、ClassmateListPage、ClassmateDetailPage、api/profile.ts |
| `03-posts.md` | 首页动态与评论 | PostListPage、PostCreatePage、PostDetailPage、api/posts.ts、components/AnnouncementBanner.vue |
| `04-activities.md` | 活动：聚会报名、投票、接龙 | ActivityListPage、ActivityCreatePage、ActivityDetailPage、api/activities.ts |
| `05-announcements.md` | 公告与置顶 | AnnouncementListPage、AnnouncementDetailPage、AnnouncementCreatePage、api/announcements.ts |
| `06-albums-photos.md` | 相册与照片、照片评论 | AlbumListPage、AlbumCreatePage、AlbumDetailPage、PhotoDetailPage、api/albums.ts |
| `07-birthdays.md` | 生日祝福 | BirthdayPage、api/birthdays.ts |
| `08-notifications.md` | 系统通知中心 | NotificationsPage、api/notifications.ts |
| `09-reports.md` | 举报（复用组件） | components/ReportButton.vue、api/reports.ts |
| `10-admin.md` | 管理后台：用户/审核/内容/活动/举报/日志 | AdminLayout、Admin*Page、api/admin.ts |
| `11-splash.md` | 开屏页（复刻 Web 动画 + 音频） | SplashPage |

# 三、已确认的关键决策（贯穿所有模块）

1. 管理后台完整做，按角色（classmate / moderator / super_admin）区分 App 内可见模块。
2. 实时刷新：第一版采用"前台自适应短轮询"（仅前台 + 屏幕可见时轮询，默认 5 秒，切后台暂停，回前台立即补拉一次 `events/since`）。SSE 长连接作为后续可选升级项预留接口，第一版不实现。
3. 离线推送（FCM/APNs）第一版不做，仅在文档中预留 device token 上报设计。
4. 开屏页复刻 Web 效果，每次冷启动展示，默认播放入场音频，可点击跳过。
5. 文风：面向 AI 编码的结构化说明，配合 openapi.yaml 即可开发。

# 四、推荐技术栈（详见 00-foundation.md）

Flutter 3.x + Dart 3.x；状态管理 Riverpod；路由 go_router；网络 dio；序列化 freezed + json_serializable；安全存储 flutter_secure_storage；图片 cached_network_image；选图 image_picker；音频 just_audio/audioplayers；国际化/格式化 intl。

# 五、全局红线（所有模块必须遵守）

- 全站登录访问；未审核通过不得访问任何内部内容。
- 联系方式默认不公开，按后端返回的可见性展示；返回 null 即"未公开"，不得猜测/绕过。
- 生日只展示月份，绝不出现年份/具体日期。
- 动态/评论/照片说明/生日祝福为"真实姓名 / 昵称"二选一展示（本项目不做匿名）；后台始终保留真实作者。
- 活动报名/投票/接龙/发起一律实名。
- 禁止实现私信、小群、群聊、点对点聊天；通知中心仅为系统通知。
- token 存安全存储，不写日志；权限以后端为准，客户端隐藏入口只是体验优化。
- 禁止猜测/伪造接口；本文档要求但 openapi.yaml 中不存在的端点（如修改密码/找回密码），标记为"待后端提供"，不得编造。
