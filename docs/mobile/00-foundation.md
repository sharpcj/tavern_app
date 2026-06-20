文章标题：移动端开发需求 · 00 通用基础

> 本页定义全局底座：技术栈、网络与 JWT、主题、路由守卫、实时刷新、共享组件。其余模块页默认基于本页约定。源码依据：`frontend/src/api/client.ts`、`stores/auth.ts`、`router/index.ts`、`layouts/DefaultLayout.vue`、`layouts/AdminLayout.vue`、`styles/main.css`、`composables/useRealtimeEvents.ts`、`api/events.ts`、`components/UserAvatar.vue`。

# 一、推荐技术栈

| 关注点 | 方案 | 说明 |
| --- | --- | --- |
| SDK | Flutter 3.x + Dart 3.x | Android + iOS |
| 状态管理 | Riverpod（flutter_riverpod + riverpod_annotation） | 全局 auth 状态、各 feature 的 notifier |
| 路由 | go_router | 声明式 + redirect 守卫，对齐 Web router.beforeEach |
| 网络 | dio | 拦截器注入 JWT、401 刷新、错误映射 |
| 序列化 | freezed + json_serializable | 模型不可变，对齐 openapi schema |
| 安全存储 | flutter_secure_storage | access/refresh token |
| 轻量存储 | shared_preferences | 实时 cursor、轮询间隔等非敏感配置 |
| 网络图片 | cached_network_image | 处理签名 URL |
| 选图 | image_picker | 头像、动态图、照片上传 |
| 音频 | just_audio 或 audioplayers | 开屏入场音频 |
| 格式化 | intl | 中文时间格式 |

状态管理若改用 Bloc，须全局统一，不混用。

# 二、API Base URL

源码 `client.ts`：Web 端默认 `${protocol}//${hostname}:8000/api`，可被 `VITE_API_BASE_URL` 覆盖；所有业务接口前缀 `/api/v1/`。

移动端要求：

- Base URL 必须可配置（`--dart-define=API_BASE_URL=...` 或运行期配置），默认值开发指向 `http://<dev-host>:8000/api`，生产指向正式域名 `https://<domain>/api`。
- 不得硬编码 localhost（手机上 localhost 指向手机自身）。
- 业务接口统一在 base 之上拼 `/v1/...`（与 Web 一致：base 已含 `/api`，业务路径以 `/v1/` 开头）。

# 三、认证与 JWT

源码依据 `stores/auth.ts` + 后端 `SIMPLE_JWT`：

- 登录：`POST /v1/auth/token/`，body `{ email, password }` → `{ access, refresh }`。
- 刷新：`POST /v1/auth/token/refresh/`，body `{ refresh }` → `{ access, refresh }`。
- 当前用户：`GET /v1/auth/me/` → CurrentUser。
- access 有效期 30 分钟，refresh 7 天，**后端开启 ROTATE_REFRESH_TOKENS**，每次刷新都会返回新的 refresh，客户端必须用新值覆盖旧值。
- 请求头：`Authorization: Bearer <access>`。
- token 存 `flutter_secure_storage`（Web 用 localStorage 的 `tavern_access_token` / `tavern_refresh_token`，移动端用安全存储替代）。

## 全局 auth 状态（对齐 Web auth store 的 getters）

AuthNotifier 至少暴露：

| 状态/方法 | 含义（Web 等价） |
| --- | --- |
| isAuthenticated | 有 access token |
| currentUser | `/auth/me/` 返回的 CurrentUser |
| userLoaded | 是否已加载过当前用户 |
| role / roleDisplay | currentUser.role / role_display |
| isModeratorOrAbove | role == moderator 或 super_admin |
| isReviewApproved | review_status == approved |
| isAccountNormal | account_status == normal |
| isAccountBanned | account_status == banned |
| isAccountRestricted | account_status == restricted |
| login(email, password) | 登录并加载当前用户 |
| loadCurrentUser() | 拉 `/auth/me/`，失败时尝试刷新再拉，仍失败则清空登录态 |
| refreshSession() | 用 refresh 换新 token |
| logout() / clearAuth() | 清空 token + 用户 + 停止实时轮询 |

Web 的 loadCurrentUser 容错逻辑（必须复刻）：先调 `/auth/me/`；失败则尝试 refresh；refresh 成功再调一次 `/auth/me/`；仍失败则 clearAuth。

# 四、dio 拦截器

源码 `client.ts` 只做了"注入 Bearer"。移动端在此基础上补强（Web 的刷新逻辑分散在 auth store，移动端集中到拦截器更稳）：

1. 请求拦截：注入 `Authorization: Bearer <access>`（登录/注册/刷新接口除外）。
2. 响应错误拦截：
   - 401：用 refresh 刷新 access（并发请求只触发一次刷新，其余排队等待刷新结果后重放），刷新成功重放原请求；刷新失败 → clearAuth + 跳登录。
   - 其它错误 → 映射为 ApiException，携带后端错误码字符串。
3. 超时：默认 10 秒（对齐 Web axios timeout 10_000）；上传接口可放宽。

## 统一错误码（后端返回的稳定字符串）

```text
ACCOUNT_PENDING_REVIEW   待审核 → 跳审核状态页
ACCOUNT_REJECTED         审核拒绝 → 审核状态页展示原因
ACCOUNT_BANNED           已封禁 → 审核状态/受限提示
PERMISSION_DENIED        无权限 → 提示并退回
CONTENT_REMOVED          内容已删除/隐藏 → 提示并刷新
VALIDATION_ERROR         表单校验失败 → 字段/整体提示
RATE_LIMITED             触发限流 → "操作过于频繁，请稍后再试"
```

未列出的错误码兜底为友好提示。具体响应结构以 openapi.yaml 为准。

## 限流（后端实际配置，移动端需自保）

匿名 60/min、已认证 600/min、登录 10/min、注册 5/hour、上传 30/hour、评论 120/hour、举报 30/hour、实时 20/min。要求：按钮 loading + 防抖，避免重复提交；轮询间隔不低于约定值。

# 五、媒体文件访问（签名 URL）

- 上传文件不走公开 `/media/`（后端对 `/media/` 返回 404）。
- 访问走 `/api/v1/media/<id>/file/?token=...`，token 为 Django signing 生成，有效期约 1 小时。
- 接口返回的图片字段（avatar_url、动态 images、相册 cover_url、照片 image_url 等）已是可访问 URL，**直接使用，不要自行拼 /media/ 路径**。
- 缓存以"接口返回的完整 URL"为 key；URL 会随刷新变化，不要把过期 URL 当永久地址缓存。
- 图片 401/403/404 → 按"已失效"处理，重新拉取所在列表/详情取新 URL。

# 六、主题规范（对齐 styles/main.css 与各页 scoped 样式）

## 颜色

| 用途 | 色值 |
| --- | --- |
| 页面背景 | #F5F7FB |
| 卡片背景 | #FFFFFF |
| 主文字 | #1F2937 |
| 次要文字（muted） | #6B7280 |
| 更浅辅助文字（时间戳） | #9CA3AF |
| 内容文字 | #374151 / #4B5563 |
| 主色（主按钮/链接） | #2563EB（链接也用 #409EFF 系，Element 默认蓝） |
| 边框/分隔线 | #E5E7EB |
| 管理后台侧栏底色 | #1F2937（白字） |
| 管理后台内容区底色 | #F9FAFB |
| 未读通知高亮底 | #FFF7ED |
| 公告横幅底/边 | 背景 #FFFBEB，边框 #FBBF24，分隔 #FDE68A |
| 选中卡片（生日对象） | 边框 #409EFF，背景 #ECF5FF |
| 危险/删除 | 红色系 |

## 字体与卡片

- 字体：PingFang SC / Microsoft YaHei（中文），Inter（英文数字）。移动端用系统中文字体即可。
- 卡片（page-card）：白底、圆角 16（移动端可 12）、阴影 `0 16px 40px rgba(15,23,42,0.08)`（移动端可减弱为 `0 8px 24px rgba(15,23,42,0.06)`）、内边距 桌面 32 / 移动 16。

## 标签色映射（多处复用，务必一致）

- 活动类型：gathering → 绿(success)，voting → 橙(warning)，chain → 灰(info)。
- 活动状态：open → 绿(success)，closed → 灰(info)，finished → 默认(无色)，其它(cancelled/preparing) → 红(danger)。
- 置顶：红色(danger) "置顶" 标签。
- 公告已读确认：已读 → 绿(success)，待确认 → 橙(warning)。
- 审核状态：approved → 绿，rejected → 红，need_more_info → 橙，其它 → 灰(info)。

## 时间格式

- 列表/详情普遍用：`月 日 时:分`（Web 用 `toLocaleDateString('zh-CN', { month:'short', day:'numeric', hour:'2-digit', minute:'2-digit' })`）。
- 通知中心与操作日志用完整：`toLocaleString('zh-CN')`。

# 七、路由与守卫（对齐 router/index.ts beforeEach）

## 路由表（Web 路径 → 页面 → meta）

普通区（DefaultLayout）：

| path | name | 守卫 meta |
| --- | --- | --- |
| `/` | splash | 无需登录 |
| `/home` | home（动态列表） | 需登录 + 审核通过 |
| `/register` | register | 仅游客 |
| `/login` | login | 仅游客 |
| `/community-convention` | community-convention | 无需登录 |
| `/review-status` | review-status | 需登录 |
| `/profile/edit` | profile-edit | 需登录 + 审核通过 |
| `/classmates` | classmate-list | 需登录 + 审核通过 |
| `/classmates/:accountId` | classmate-detail | 需登录 + 审核通过 |
| `/posts/create` | post-create | 需登录 + 审核通过 |
| `/posts/:id` | post-detail | 需登录 + 审核通过 |
| `/activities` | activity-list | 需登录 + 审核通过 |
| `/activities/create` | activity-create | 需登录 + 审核通过 |
| `/activities/:id` | activity-detail | 需登录 + 审核通过 |
| `/announcements` | announcement-list | 需登录 + 审核通过 |
| `/announcements/create` | announcement-create | 需登录 + 审核通过 + 管理权限 |
| `/announcements/:id` | announcement-detail | 需登录 + 审核通过 |
| `/albums` `/albums/create` `/albums/:id` | album-* | 需登录 + 审核通过 |
| `/photos/:id` | photo-detail | 需登录 + 审核通过 |
| `/birthdays` | birthdays | 需登录 + 审核通过 |
| `/notifications` | notifications | 需登录 + 审核通过 |

管理区（AdminLayout，整体 meta：需登录 + 审核通过 + 管理权限）：

| path | name |
| --- | --- |
| `/admin` | 重定向到 `/admin/users` |
| `/admin/users` | admin-users |
| `/admin/users/review` | admin-review |
| `/admin/contents` | admin-contents |
| `/admin/activities` | admin-activities |
| `/admin/reports` | admin-reports |
| `/admin/audit-logs` | admin-audit-logs |

兜底：未匹配 → not-found。

## 守卫逻辑（必须逐条复刻 beforeEach）

进入路由前：若已登录但 currentUser 未加载，先 `loadCurrentUser()`。然后：

1. 目标为"仅游客"页（login/register）且已登录：approved+normal → 去 home；否则 → 去 review-status。
2. 目标"无需登录"：放行。
3. 未登录：→ login，并带 `redirect=目标路径`。
4. 账号 banned：强制停在 review-status（非该页则跳过去）。
5. review_status != approved：强制停在 review-status。
6. 账号 restricted 且目标未显式允许受限用户：跳 review-status。
7. 目标需要管理权限（requiresModerator）但当前非 moderator/super_admin：→ home。
8. 其余放行。

go_router 用 redirect 实现以上；App 启动加载 token 后先定首屏落点（approved+normal → home，否则 review-status，未登录 → splash/login）。

## 登录后跳转（对齐 LoginPage）

登录成功后若 approved+normal：跳 `redirect` 查询参数指定页（但若 redirect 是 login/register 则改去 home）；否则跳 review-status。

# 八、导航结构

## 普通区（DefaultLayout）

Web 顶栏入口（审核通过用户可见）：活动、相册、公告、生日、通讯录、系统通知（带未读角标）、举报处理（仅 moderator+）；右上角头像下拉：编辑个人资料、退出。未登录：注册、登录。未审核通过：审核状态。移动端 Web 用抽屉菜单（el-drawer，rtl，78%）承载同样入口。

移动端 App 建议：底部导航覆盖主入口（如 动态/活动/相册/生日/我的），其余（通讯录、公告、系统通知含角标）放顶部或"我的"页；保证覆盖 Web 的全部入口。退出登录放"我的"/用户菜单。

未读角标：进入时拉 `GET /v1/notifications/unread-count/`，并在收到 `notification.created`/`notification.read` 实时事件时刷新（对齐 DefaultLayout）。顶栏头像来源 `GET /v1/me/profile/` 的 avatar_url。

## 管理区（AdminLayout）

Web 为深色侧栏（#1F2937 白字）+ 菜单：用户管理、用户审核、内容管理、活动管理、举报处理、操作日志，底部"返回前台"。移动端用深色风格的独立管理区（顶部 tab 或侧滑），仅 moderator+ 可进入。

# 九、实时刷新（前台自适应短轮询）

源码依据 `composables/useRealtimeEvents.ts` + `api/events.ts`。第一版采用轮询模式（Web 的默认模式，SSE 为开关项，移动端第一版不接 SSE）。

## 接口

- 补拉：`GET /v1/events/since/?cursor=N` → `{ results: RealtimeEvent[], latest_cursor: number }`。
- RealtimeEvent：`{ id, type, target_type, target_id, payload, created_at }`。
- （预留不接）SSE：`GET /v1/events/stream/?cursor=N`（text/event-stream，需带 Bearer 头）。

## 事件类型（RealtimeEventType，后端枚举）

```text
post.created            动态发布
post.updated            动态更新
comment.created         动态评论
album.photo.created     相册照片上传
photo.comment.created   照片评论
announcement.created    公告发布
activity.updated        活动更新
notification.created    系统通知创建
notification.read       系统通知已读
```

## RealtimeService 行为（复刻 useRealtimeEvents 语义）

1. cursor：本地持久化 last_event_id（Web 存 localStorage `tavern_realtime_last_event_id`）。每次拉取后用 `max(已处理事件 id, latest_cursor)` 更新；只增不减。
2. 仅当"已认证 + 审核通过 + 账号正常"才启动（Web 的 canUseRealtime）。
3. 启动条件下：前台 + 屏幕可见时定时轮询 `events/since`，默认间隔 5 秒（做成常量，Web 原值 3000ms，移动端放宽到 5000ms）。
4. App 切后台（paused/inactive）立即停止轮询；回前台（resumed）立即补拉一次再恢复定时（对齐 Web 的 visibilitychange 行为）。用 `WidgetsBindingObserver` 实现。
5. 拉取失败静默忽略，下个 tick 或回前台自然恢复，不弹错误。
6. 事件分发：全局 Stream/事件总线广播，各页订阅关心的类型做局部刷新（具体每页订阅哪些事件见各模块页）。
7. 登录/审核状态变化时重建连接（对齐 DefaultLayout 的 watch + refreshRealtimeConnection）；退出登录停止。

## 升级预留（不实现，仅设计）

- 抽象 RealtimeService 接口，轮询为默认实现；未来可加 SSE 实现（解析 `data:` 行），配置开关切换，业务层无感（仍用同样的 RealtimeEvent 与 cursor）。
- 离线推送：第一版不做。预留"登录后上报 device token、退出注销"的占位设计，未来后端补推送下发。

# 十、共享组件

## UserAvatar（对齐 components/UserAvatar.vue）

圆形头像；无 src 时显示灰底人形占位（背景 #E5E7EB，图标色 #6B7280）。参数：src、size（默认 40）。

## ReportButton

详见 `09-reports.md`，封装为可复用组件，参数 targetType + objectId。

## 其它建议封装

- 分页列表（下拉刷新 + 上拉加载更多，对齐 Web 的 el-pagination + page/page_size，pageSize 普遍为 20）。
- 空状态（对齐 el-empty 文案，如"暂无活动""还没有动态，来发布第一条吧"）。
- 加载骨架（对齐 el-skeleton）。
- 确认对话框（对齐 ElMessageBox.confirm，删除类操作均二次确认）。
- 轻提示（对齐 ElMessage 的 success/warning/error）。

# 十一、分页约定

所有列表接口为 DRF 标准分页：`{ count, next, previous, results }`。Web 普遍 `page_size=20`（部分聚合场景用 50，如公告横幅取 50、生日祝福列表 50、举报 50）。移动端用无限滚动时仍走 page 递增，保留 count 判断是否还有下一页。
