文章标题：高中同班同学社区移动端（Flutter）开发需求文档

> 说明：本文件是移动端需求的「总览版」，适合通读整体背景。更细、按模块逐页拆分、与 Web 前端代码逐行对齐的版本在 `docs/mobile/` 目录（含总索引 `docs/mobile/README.md` 与 00-foundation、01-auth … 11-splash 各模块页）。**实际开发请以 `docs/mobile/` 子文档为准**：它的接口路径与枚举值已与代码交叉核对、信息密度更高、便于按模块加载。本总览版与子文档内容一致，如两者出现差异，以 `docs/mobile/` 子文档 + `docs/api/openapi.yaml` 为准。

# 一、文档说明

## 文档目的

本文档面向使用 AI 编码工具开发本项目移动端 App 的场景。它把"高中同班同学社区网站"已上线的 Web 第一版需求、交互、权限、隐私规则，转译成一份可直接指导 Flutter 移动端开发的需求说明。

AI 编码者应同时使用以下两份资料：

- 本文档：产品需求、页面清单、交互流程、权限矩阵、状态管理、主题规范、移动端特有约束。
- `docs/api/openapi.yaml`（或 `docs/api/openapi.json`）：后端 REST API 的完整契约，包含每个接口的路径、方法、请求参数、请求体、返回结构、认证方式。本文档描述"做什么、怎么交互"，API 文档描述"调哪个接口、传什么、返回什么"。两者配合使用。

## 与既有资料的关系

本文档不替代、也不修改以下权威资料，遇到冲突时以它们为准：

- `docs/classmate-community-whitepaper.md`：产品与治理总纲（隐私、匿名、实名、禁止事项等原则）。
- `AGENTS.md`：工程与安全约束。
- `docs/project-development-module-plan.md`：模块划分与依赖。
- `docs/api/openapi.yaml`：接口契约。

## 移动端开发的核心要求

1. 功能与 Web 端保持一致，包含面向普通用户的全部模块，以及面向管理会员、超级管理员的管理后台模块。App 内根据登录用户的角色动态展示对应模块。
2. 页面整体效果、风格、配色尽量与 Web 端一致（见第八章主题规范）。
3. 所有敏感权限判断由后端负责，移动端只做展示层的隐藏与引导，不得把权限判断当作安全边界。
4. 严格遵守白皮书的隐私、匿名、实名、生日最小展示等原则，以及"不实现私信、小群、群聊"的禁止事项。

# 二、产品背景与范围

## 产品定位

本应用是面向高中同班同学的私密线上社区，不是公开论坛，也不是泛社交平台。核心原则：身份可信、访问受限、内容可管、分享自愿、隐私优先。所有用户必须经管理员审核通过后才能访问站内内容。

## 移动端第一版范围

包含以下功能模块（与 Web 第一版对齐）：

- 账号注册、登录、身份审核门控。
- 个人资料维护、同学通讯录（联系方式分级可见）。
- 首页动态与评论（两级扁平回复、真实姓名/昵称展示）。
- 活动：聚会报名、投票、接龙（实名参与）。
- 公告（置顶、有效期、已读确认）。
- 相册与照片、照片评论。
- 生日祝福（仅展示月份、本月生日同学、祝福留言）。
- 系统通知中心。
- 举报入口。
- 管理后台：用户管理、用户审核、内容管理、活动管理、举报处理、操作日志（按角色可见）。
- 开屏页（复刻 Web 的逐字动画 + 入场音频，每次冷启动展示）。
- 前台自适应轮询的"准实时刷新"。

## 明确不做（第一版）

- 离线推送（FCM / APNs）。第一版不做，但后端与客户端预留 device token 上报接口设计（见第七章实时刷新与第十二章未来拓展）。
- 站内私信、小群、群聊、临时讨论组、点对点聊天（白皮书永久禁止项）。
- 匿名到无法追溯的发布（后台始终保留真实作者）。
- 生日年份、具体日期（只允许月份）。

# 三、技术栈与工程约定

## 推荐技术栈

以下为推荐选型，AI 开发时如无特殊理由应采用，以保证一致性：

| 关注点 | 推荐方案 | 说明 |
| --- | --- | --- |
| 语言/SDK | Dart 3.x + Flutter 3.x（稳定版） | 目标平台 Android + iOS |
| 状态管理 | Riverpod（推荐 `flutter_riverpod` + `riverpod_annotation`） | 类型安全、可测试、适合按 feature 分层 |
| 路由 | `go_router` | 声明式路由 + 路由守卫，对齐 Web 的 router guard 逻辑 |
| 网络 | `dio` | 拦截器机制对齐 Web 的 axios（注入 JWT、统一错误处理、token 刷新） |
| JSON 序列化 | `json_serializable` + `freezed` | 数据模型不可变、模式与 OpenAPI schema 一一对应 |
| 本地存储 | `flutter_secure_storage`（token）+ `shared_preferences`（轻量配置、cursor） | token 必须存安全存储，不可明文 |
| 图片加载 | `cached_network_image` | 带缓存的网络图片，处理签名 URL |
| 图片选择/上传 | `image_picker` + `dio` 的 `MultipartFile` | 头像、动态图片、照片上传 |
| 音频（开屏） | `audioplayers` 或 `just_audio` | 播放开屏入场音频 |
| 日期格式化 | `intl` | 中文时间格式 |
| 表单校验 | Flutter 原生 `Form` + `TextFormField` validator | 对齐 Web 的表单规则 |

如需替换状态管理为 Bloc，可整体替换，但需在一处统一，不要混用。

## 工程目录建议（按 feature 分层）

```text
lib/
  main.dart
  app.dart                      # MaterialApp.router、主题注入
  core/
    config/                     # 环境配置、API base url、轮询间隔等常量
    network/
      dio_client.dart           # dio 实例 + 拦截器（JWT、刷新、错误）
      api_exception.dart        # 统一错误码映射
    storage/                    # secure storage / prefs 封装
    theme/                      # 颜色、字体、组件主题（对齐 Web）
    router/
      app_router.dart           # go_router 配置
      route_guard.dart          # 鉴权 + 审核状态 + 角色守卫
    realtime/
      realtime_service.dart     # 前台轮询 events/since + 事件分发
  features/
    auth/                       # 注册、登录、当前用户、审核状态
    profile/                    # 个人资料、通讯录
    posts/                      # 动态、评论
    activities/                 # 活动（聚会/投票/接龙）
    announcements/              # 公告
    albums/                     # 相册、照片、照片评论
    birthdays/                  # 生日祝福
    notifications/              # 系统通知中心
    reports/                    # 举报（组件 + 提交）
    admin/                      # 管理后台各页面
    splash/                     # 开屏页
  shared/
    widgets/                    # UserAvatar、ReportButton、空状态、加载骨架等
    models/                     # 跨 feature 共享的数据模型
    enums/                      # 角色、状态、分类、可见范围等枚举
    utils/                      # 时间格式化、分页工具等
```

每个 feature 内部建议再分 `data`（API + model）、`application`（provider/notifier）、`presentation`（page + widget）。

## 数据模型生成原则

- 所有数据模型应与 `docs/api/openapi.yaml` 中 `components.schemas` 的字段一一对应，字段名、可空性、类型严格按 schema。
- 可选择用工具从 OpenAPI 生成模型/客户端骨架（如 `openapi_generator`），但生成后需对照本文档校正交互与权限。
- 枚举（角色、状态、分类、可见范围、活动类型、举报理由、通知类型等）应定义为 Dart enum，并附带"后端值 ↔ 中文展示"的映射，展示文案优先用接口返回的 `*_display` 字段。

# 四、后端对接基础

## API Base URL

- 所有业务接口前缀为 `/api/v1/`。
- Base URL 应做成可配置（编译期 `--dart-define` 或运行期配置），例如开发指向 `http://<dev-host>:8000/api`，生产指向正式域名 `https://<prod-domain>/api`。
- Web 端默认用 `当前域名:8000`，移动端没有"当前域名"概念，必须显式配置，不能硬编码 localhost。

## 认证机制（JWT）

- 登录接口 `POST /api/v1/auth/token/`，请求体 `{ email, password }`，返回 `{ access, refresh }`。
- 刷新接口 `POST /api/v1/auth/token/refresh/`，请求体 `{ refresh }`，返回新的 `{ access, refresh }`。
- 注意后端开启了 `ROTATE_REFRESH_TOKENS=True`：每次刷新都会返回新的 refresh token，客户端必须用新返回的 refresh 覆盖旧的。
- token 生命周期：access 30 分钟，refresh 7 天。
- 所有需要认证的请求在 Header 加 `Authorization: Bearer <access>`。
- access 与 refresh 必须存入 `flutter_secure_storage`，不可放明文 prefs，不可写日志。

## dio 拦截器要求

1. 请求拦截器：自动注入 `Authorization` 头（除登录/注册/刷新本身）。
2. 响应错误拦截器：
   - 遇到 401，先尝试用 refresh 刷新 access（注意并发请求只刷新一次，其余排队等待），刷新成功则重放原请求；刷新失败则清空 token、跳转登录页。
   - 其它错误码映射为统一的 ApiException，携带后端返回的错误码字符串（见下）。
3. 超时建议 10 秒（对齐 Web 的 axios timeout），上传接口可适当放宽。

## 统一错误码

后端返回稳定的错误码字符串，移动端应据此给出对应中文提示与跳转，至少处理：

```text
ACCOUNT_PENDING_REVIEW   账号待审核 -> 跳转审核状态页
ACCOUNT_REJECTED         审核拒绝 -> 审核状态页展示原因
ACCOUNT_BANNED           已封禁 -> 审核状态页/受限提示
PERMISSION_DENIED        无权限 -> 提示并退回上一页
CONTENT_REMOVED          内容已被删除/隐藏 -> 提示并刷新列表
VALIDATION_ERROR         表单校验失败 -> 字段级或整体提示
RATE_LIMITED             触发限流 -> 提示稍后再试
```

具体错误响应结构以 openapi.yaml 为准；若接口返回未列出的错误码，统一兜底为友好提示。

## 限流注意

后端对部分端点限流（匿名 60/min、登录 10/min、注册 5/hour、上传 30/hour、评论 120/hour、举报 30/hour、实时 20/min）。移动端要：

- 避免重复提交（按钮 loading 态、防抖）。
- 轮询间隔不要低于约定值（见第七章），避免触发 sse/anon 限流。
- 遇到 `RATE_LIMITED` 给出"操作过于频繁，请稍后再试"提示。

## 媒体文件访问（重要）

- 上传的图片不通过公开 `/media/` 路径访问。后端对 `/media/` 直接返回 404。
- 所有媒体访问走签名 URL：`/api/v1/media/<id>/file/?token=...`，token 由后端 Django signing 生成，有效期约 1 小时。
- 接口返回的图片字段（如 `avatar_url`、动态 `images`、相册 `cover_url`、照片 `image_url`）通常已是带 token 的可访问 URL；移动端应直接使用接口返回的 URL 加载，不要自行拼接 `/media/` 路径。
- 因签名 URL 有时效，列表/详情数据刷新后 URL 可能变化。图片缓存（cached_network_image）应以"接口返回的完整 URL"为 key；不要把过期 URL 长期缓存后当作稳定地址。
- 若某张图片返回 401/403/404，按"已失效"处理：重新拉取所在列表/详情以获取新 URL。

# 五、用户角色、账号状态与权限矩阵

## 角色（role）

来自 `/api/v1/auth/me/` 的 `role` 字段，展示用 `role_display`：

| role 值 | 含义 | App 内可见范围 |
| --- | --- | --- |
| `classmate`（普通同学） | 普通用户 | 全部普通用户模块，不可见管理后台入口 |
| `moderator`（管理会员） | 协助治理 | 普通模块 + 举报处理、内容管理等治理模块 |
| `super_admin`（超级管理员） | 完整治理 | 全部模块，含用户审核、角色分配、活动删除、操作日志 |

注：Web 端 `isModeratorOrAbove` 判断为 `role === 'moderator' || role === 'super_admin'`。具体每个管理接口的最小角色要求以 openapi.yaml 与后端 403 为准；移动端 UI 按"管理会员可见治理类、超级管理员可见全部管理类"展示，越权操作以后端返回为最终裁决。

## 审核状态（review_status）与账号状态（account_status）

`/api/v1/auth/me/` 返回 `review_status` 与 `account_status`，对应展示字段 `review_status_display`、`account_status_display`：

- review_status：`pending`（待审核）/ `approved`（审核通过）/ `rejected`（审核拒绝）/ `need_more_info`（需补充资料）等。
- account_status：`normal`（正常）/ `restricted`（已限制）/ `banned`（已封禁）等。

## 路由/页面访问规则（对齐 Web router guard）

移动端路由守卫应实现与 Web 一致的逻辑：

1. 未登录（无有效 token）：只能访问开屏页、登录、注册、社区公约页。访问其它页一律重定向登录页，并记录目标路由用于登录后跳回。
2. 已登录但非"审核通过 + 账号正常"：只能停留在"审核状态页"（含补充资料入口）。不能进入任何内部社区页面。
3. 已登录 + approved + normal：可访问全部普通用户页面。
4. 账号 banned：强制停留在审核状态/受限提示页。
5. 账号 restricted：默认退回审核状态页（除非该页面显式允许受限用户访问）。
6. 需要管理权限的页面（管理后台、发布公告等）：非 moderator/super_admin 一律退回首页。

守卫触发时机：App 启动加载到 token 后，先调用 `/api/v1/auth/me/` 拉取当前用户，再根据上述规则决定首屏落点（已审核通过进首页，否则进审核状态页）。

## 普通用户与管理员的内容可见差异

同一个内容接口，普通用户与管理员看到的字段不同（后端做字段级过滤）。移动端不要试图在客户端"还原"被隐藏的字段。典型差异：

- 匿名/昵称展示：普通用户只看到 `display_name`；管理员相关接口才会带真实作者信息（如管理内容列表）。
- 联系方式：通讯录详情对普通用户按可见范围返回 null 或脱敏（见第六章 6.2）。
- 审核材料、审核备注、举报记录、操作日志：仅管理接口返回，普通接口绝不返回。

# 六、功能模块详细需求

说明：每个模块给出"页面清单 + 交互要点 + 对应 API + 数据模型映射"。API 路径均为 `/api/v1/` 前缀下的相对路径；请求/响应字段以 openapi.yaml 为准，本文档列出关键字段与交互逻辑。

## 6.1 账号与身份审核（auth）

### 页面

- 注册页（RegisterPage 对应）
- 登录页（LoginPage 对应）
- 审核状态页（ReviewStatusPage 对应）
- 社区公约页（CommunityConventionPage 对应，前端静态页，注册前可访问）

### 注册

- 接口：`POST /auth/register/`
- 必填字段：`email`、`password`、`password_confirm`、`real_name`（真实姓名）、`nickname`（昵称）、`high_school`（高三所在学校）、`high_school_class`（高三所在班级）；选填 `extra_info`（其它信息）。
- 表单校验（对齐 Web）：邮箱格式；密码至少 8 位；两次密码一致；真实姓名/昵称/学校/班级必填。
- 必须有"我已阅读并同意《社区公约》"勾选项，未勾选禁止提交。公约文案为前端静态内容，基于白皮书，含免责声明/责任边界，命名统一用"社区公约"（不要叫"用户协议"）。
- 字段提示文案：真实姓名"用于身份审核和活动实名，不会默认公开"；昵称"发动态、评论时默认显示的名称"。
- 提交成功后提示"注册申请已提交，请等待管理员审核"，跳转登录页。注册不直接登录。

### 登录

- 接口：`POST /auth/token/`，请求 `{ email, password }`。
- 登录成功后调用 `/auth/me/` 加载当前用户：
  - 若 approved + normal：跳转登录前的目标页（或首页）。
  - 否则：跳转审核状态页。

### 当前用户

- 接口：`GET /auth/me/`，返回 CurrentUser（id、account_id、email、real_name、nickname、role、role_display、review_status、review_status_display、account_status、account_status_display、review_message、high_school、high_school_class、extra_info、date_joined 等）。
- `account_id` 是 UUID，是用户在系统内的稳定唯一标识（用于通讯录详情、判断"是否本人作者"等），不要用自增 id 做业务标识。
- 当前用户信息应缓存在全局状态（AuthNotifier），并在 token 变化、刷新成功后更新。

### 审核状态页

- 展示 `review_status_display`、`account_status_display`、`review_message`（审核留言/拒绝原因/需补充说明）。
- 提供退出登录入口。
- 若状态为 need_more_info，按后端能力提供补充资料入口（如有对应接口则接入；无则展示提示等待管理员）。

### 退出登录

- 清空安全存储中的 access/refresh 与当前用户状态，停止实时轮询，跳转登录页。

## 6.2 个人资料与通讯录（profile）

### 页面

- 个人资料编辑页（ProfileEditPage 对应）
- 通讯录列表页（ClassmateListPage 对应）
- 同学详情页（ClassmateDetailPage 对应）

### 个人资料

- 我的资料：`GET /me/profile/`；更新：`PATCH /me/profile/`（含头像时用 multipart）。
- ProfileData 关键字段：real_name、nickname、email、avatar_url、avatar_visible、real_name_visible、city、occupation、bio、birthday_month（1-12 或 null）、show_birthday、phone、phone_visibility、wechat、wechat_visibility、email_visibility、contact_visible_to（账号 id 列表）。
- 三项联系方式（phone、wechat、email）各自独立控制可见范围，取值：
  - `everyone`（已审核同学可见）
  - `selected`（仅指定同学可见，配合 contact_visible_to）
  - `only_me`（仅自己可见）
- 头像上传：选图后以 multipart 字段 `avatar` 提交；其余字段以普通字段提交。更新成功后刷新全局头像（导航栏头像）。
- 生日设置：只能选月份（1-12），并有 `show_birthday` 开关。界面绝不提供年份、日期输入。
- 编辑页须有隐私提示：默认保守策略，联系方式默认不公开，用户主动选择后才展示。

### 通讯录

- 列表：`GET /classmates/`，支持 `search`、`city`、`occupation`、`page`、`page_size`。筛选参数白名单化，不要自造参数。
- 列表项 ClassmateListItem：account_id、real_name、nickname、avatar_url、city、occupation、bio、birthday_month。
- 详情：`GET /classmates/{account_id}/`，返回 ClassmateDetail，比列表多 `email`、`phone`、`wechat`（均可能为 null）。
- 关键交互：联系方式是否展示由后端按对方的可见范围设置决定。返回 null 即表示"对当前用户不可见"，UI 显示为"未公开"，不要展示空白让人误解。不得尝试绕过或猜测。
- 支持按姓名/城市/行业搜索（搜索框 + 可选筛选）。

## 6.3 首页动态与评论（posts）

### 页面

- 动态列表页 / 首页（PostListPage 对应，登录后默认首屏）
- 动态发布页（PostCreatePage 对应）
- 动态详情页（PostDetailPage 对应，含评论区）

### 动态列表

- 接口：`GET /posts/`，支持 `category`、`page`、`page_size`。分页为 DRF 标准分页（count/next/previous/results）。
- 列表项 PostListItem：id、display_name、content、images（URL 数组）、category、category_display、is_pinned、comment_count、created_at、updated_at。
- 置顶动态用标签突出（对齐 Web 的"置顶"红色标签）。
- 分类筛选：分类枚举固定 8 项（life 生活近况、old_photos 老照片、reunion 同学聚会、teacher 老师相关、work_city 工作与城市、family 家庭与成长、help 求助与互助、chat 闲聊）。展示用 category_display。
- 列表支持下拉刷新 + 上拉加载更多。

### 发布动态

- 接口：`POST /posts/`，multipart。字段：`content`、`category`、`display_mode`（`real_name` 或 `nickname`）、`uploaded_images`（可多张，字段名重复 append）。
- display_mode 是动态的"展示身份"，二选一：真实姓名 或 昵称（本项目动态/评论不做匿名，只做真实姓名/昵称二选一）。
- 图片多选上传，需做大小/类型/数量的客户端预校验（最终以后端校验为准），上传中显示进度/loading。

### 动态详情与编辑/删除

- 详情：`GET /posts/{id}/`，PostDetail 含 author_id、author_real_name、display_name、content、images、category、display_mode、is_pinned 等。
- 仅作者本人（`author_id === 当前用户 account_id`）可见"编辑""删除"。编辑 `PATCH /posts/{id}/`；删除 `DELETE /posts/{id}/`。
- 每条动态有举报入口（target_type=`post`）。

### 评论与回复（两级扁平模型）

这是重点交互，需精确复刻：

- 评论列表：`GET /posts/{id}/comments/`（返回 results 数组）。
- 发评论：`POST /posts/{id}/comments/`，`{ content, display_mode }`。
- 回复：`POST /comments/{commentId}/replies/`，`{ content, display_mode }`。
- 删除评论/回复：`DELETE /comments/{commentId}/`（仅作者本人可见删除按钮）。
- 数据结构：顶层 CommentItem 含 `replies` 数组（CommentReply）。回复结构里有 `reply_to`、`reply_to_display_name`，用于展示"回复 某某"。
- 展示模型说明："两级展示 + 任意评论可继续回复"——即视觉上只有两层（顶层评论 + 其下的回复列表），但用户可以对任意一条回复再点"回复"，新回复仍归入同一顶层评论的 replies 中，并通过 `reply_to_display_name` 标注回复对象。不要做成无限缩进的多级树。
- 每条评论/回复独立有"回复""举报"（target_type=`comment`），作者本人可见"删除"。
- 发评论/回复时同样有 display_mode（真实姓名/昵称）单选。

## 6.4 活动模块（activities）

### 页面

- 活动列表页（ActivityListPage 对应）
- 活动发起页（ActivityCreatePage 对应）
- 活动详情页（ActivityDetailPage 对应，按类型呈现不同区块）

### 活动列表

- 接口：`GET /activities/`，支持 `status`、`page`、`page_size`。
- 列表项 ActivityListItem：id、title、activity_type、activity_type_display、initiator_name、status、status_display、location、start_time、deadline、signup_count、created_at。
- 三种活动类型：`gathering`（聚会报名）、`voting`（投票）、`chain`（接龙）。
- 状态：`open`（报名中/进行中）、`closed`（已截止）、`finished`（已结束）、`cancelled`（已取消）等，展示用 status_display，用不同标签色区分。

### 发起活动

- 接口：`POST /activities/`。ActivityCreatePayload：title、activity_type、description、location?、start_time?、deadline?、max_participants?、allow_guests?、contact_info?、is_multi_choice?、show_voter_names?、allow_vote_change?、vote_options?（投票选项文本数组）。
- 业务规则（来自项目约定，务必实现）：
  - 聚会报名（gathering）：必须先选开始时间 start_time；报名截止时间 deadline 必须晚于开始时间（前端校验）。"是否可带家属"不由发起人设置，而是报名人在报名时自行选择，因此发起聚会表单不出现 allow_guests 设置项的"强制"语义（带家属在报名时由报名人决定）。
  - 投票（voting）：需填写选项 vote_options（至少 2 项）、是否多选 is_multi_choice、是否展示投票人 show_voter_names、是否允许改票 allow_vote_change。
  - 接龙（chain）：以接龙记录表呈现。
- 实名提示：活动相关行为一律实名，表单和报名/投票/接龙弹窗都要明确"使用真实姓名参与"。

### 活动详情（按类型差异化）

- 接口：`GET /activities/{id}/`，ActivityDetail 含 initiator_id、initiator_name、description、location、start_time、deadline、max_participants、allow_guests、contact_info、status、is_multi_choice、show_voter_names、allow_vote_change、vote_options[]、signups[]、vote_results[]、chain_records[]。
- 聚会报名区块：
  - 展示报名名单（SignupItem：real_name、participant_count、bring_guests、note、created_at）。
  - 状态为 open 时显示"我要报名"，弹窗填写参加人数、是否带家属（由报名人选）、备注。
  - 报名：`POST /activities/{id}/signup/`，`{ participant_count, bring_guests, note }`；取消报名：`DELETE /activities/{id}/signup/`。
- 投票区块：
  - open 时展示选项，单选/多选受 is_multi_choice 控制；投票：`POST /activities/{id}/vote/`，`{ option_ids: number[] }`。
  - 展示投票结果（VoteResult：option_id、text、count、voters?）。voters 仅在 show_voter_names 为真时返回。
- 接龙区块：
  - 展示接龙记录（ChainRecordItem：real_name、will_attend、participant_count、note、created_at）。
  - open 时显示"填写接龙"，弹窗：是否参加、人数、备注；提交：`POST /activities/{id}/chain/`，`{ will_attend, participant_count, note }`。
- 活动发起人不可删除活动（白皮书规则）。普通发起人可更新状态：`POST /activities/{id}/update-status/`（具体可改范围以后端为准）。删除活动只在管理后台、由超级管理员执行。
- 每个活动有举报入口（target_type=`activity`）。
- 移动端表格类数据（报名名单、接龙列表）应使用"卡片列表"而非宽表格呈现（对齐 Web 的移动端 record-card 方案），避免横向滚动。

## 6.5 公告（announcements）

### 页面

- 公告列表页（AnnouncementListPage 对应）
- 公告详情页（AnnouncementDetailPage 对应）
- 公告发布页（AnnouncementCreatePage 对应，仅管理权限可见）

### 交互

- 列表：`GET /announcements/`；置顶列表：`GET /announcements/pinned/`（用于首页/公告页顶部置顶展示）。
- 列表项 AnnouncementListItem：id、title、publisher_name、is_pinned、require_read_confirm、expires_at、created_at、is_read。
- 详情：`GET /announcements/{id}/`，AnnouncementDetail 多 content、pinned_at、status、updated_at。
- 已读确认：当 require_read_confirm 为真且未读时，详情页展示"确认已读"按钮，调用 `POST /announcements/{id}/read-confirm/`。
- 发布/编辑/删除（仅管理权限）：`POST /announcements/`、`PATCH /announcements/{id}/`、`DELETE /announcements/{id}/`。AnnouncementPayload：title、content、is_pinned、require_read_confirm、expires_at?、status（`published`/`hidden`）。
- 列表/详情用标签标注"置顶""需确认已读""已过期"（expires_at 已过）。

## 6.6 相册与照片（albums）

### 页面

- 相册列表页（AlbumListPage 对应）
- 相册创建页（AlbumCreatePage 对应）
- 相册详情页（AlbumDetailPage 对应，照片墙）
- 照片详情页（PhotoDetailPage 对应，含照片评论）

### 交互

- 相册列表：`GET /albums/`，支持 `category`、`activity`、`page`、`page_size`。AlbumListItem：id、title、description、category、category_display、creator_name、activity、cover_url、photo_count、created_at。
- 相册分类固定 6 项：campus 高中校园、graduation 毕业照、teacher 老师合影、gathering 聚会照片、classmate_life 同学近况、memory 班级纪念。
- 创建相册：`POST /albums/`，AlbumPayload：title、description、category、activity?（可关联活动）。
- 相册详情：`GET /albums/{id}/`，含 photos[]（PhotoListItem）。
- 上传照片：`POST /albums/{albumId}/photos/`，multipart：image（File）、caption、display_mode。
- 照片详情：`GET /photos/{id}/`，PhotoDetail 含 comments[]（PhotoComment，结构与动态评论一致，含 replies、reply_to_display_name）。
- 照片评论：`POST /photos/{photoId}/comments/`，`{ content, display_mode }`；回复照片评论：`POST /photo-comments/{commentId}/replies/`。
- 删除：相册 `DELETE /albums/{id}/`、照片 `DELETE /photos/{id}/delete/`、照片评论 `DELETE /photo-comments/{id}/`（权限以后端为准，作者/创建者/管理员）。
- 照片墙用网格布局，移动端单列或双列自适应（对齐 Web 移动端 photo-grid 单列）。
- 举报：照片 target_type=`photo`，照片评论 target_type=`photo_comment`。

## 6.7 生日祝福（birthdays）

### 页面

- 生日板块页（BirthdayPage 对应：本月生日同学 + 祝福列表 + 发布祝福）

### 交互

- 本月生日同学：`GET /birthdays/current-month/`，BirthdayClassmate：account_id、real_name、nickname、display_name、avatar_url、city、birthday_month。
- 祝福列表：`GET /birthdays/wishes/`，支持 `recipient`、分页。BirthdayWish：id、recipient_account_id、recipient_name、display_name、content、display_mode、created_at。
- 发布祝福：`POST /birthdays/wishes/`，`{ recipient_account_ids?: string[], content, display_mode }`（可一次祝福多位同学，返回创建的祝福数组）。
- 删除祝福：`DELETE /birthdays/wishes/{id}/`。
- 最小展示原则（强制）：界面只展示生日月份，绝不展示年份和具体日期；只展示"本月生日同学"。对未开启 show_birthday 的同学不得通过任何方式提示其生日。
- 祝福 display_mode 同样为真实姓名/昵称。
- 祝福内容支持举报（target_type=`birthday_wish`）。

## 6.8 系统通知（notifications）

### 页面

- 通知中心页（NotificationsPage 对应）

### 交互

- 列表：`GET /notifications/`，支持 `unread`（true 只看未读）、分页。NotificationItem：id、notification_type、notification_type_display、title、content、target_type、target_object_id、target_url、is_read、read_at、created_at。
- 未读数：`GET /notifications/unread-count/`，返回 `{ unread_count }`。用于全局导航的未读红点/角标。
- 标记已读：`POST /notifications/{id}/read/`；全部已读：`POST /notifications/read-all/`。
- 通知类型（notification_type）：review_result 审核结果、announcement 公告通知、comment_reply 评论回复、activity_status 活动状态、system 系统通知。
- 点击通知按 target_type / target_object_id / target_url 跳转到对应详情页（如评论回复跳动态详情、公告跳公告详情、活动状态跳活动详情）。
- 这是"系统通知"，不是私信。绝不允许把通知做成用户间点对点聊天。
- 未读角标应在收到 `notification.created` / `notification.read` 实时事件时刷新（见第七章）。

## 6.9 举报（reports）

### 交互

- 举报是一个可复用组件（对齐 Web 的 ReportButton），出现在动态、评论、照片、照片评论、活动、生日祝福的操作区。
- 提交举报：`POST /reports/`，ReportPayload：target_type、object_id、reason、description。
- target_type 取值：`post`、`comment`、`photo`、`photo_comment`、`activity`、`birthday_wish`。
- 举报理由（reason）固定 8 项：privacy 涉及隐私、false_info 内容不实、abuse 攻击辱骂、ad 广告推广、fraud 诈骗或诱导转账、illegal 违法违规、copyright 侵犯肖像权或著作权、other 其他原因。
- 交互：点"举报"弹出底部弹窗/对话框，选理由 + 选填补充说明，提交后提示"举报已提交，管理员会尽快处理"。
- 举报组件接收 targetType 与 objectId 两个参数，封装成可复用 Widget。

## 6.10 管理后台（admin）

管理后台为完整功能，按角色展示。建议在 App 内做成独立的"管理"入口（如底部 tab 或侧滑菜单项），仅 moderator/super_admin 可见；进入后是管理专属的页面集合（对齐 Web 的 AdminLayout 侧边菜单）。

### 页面与接口

| 页面 | 对应 Web | 关键接口 | 最低角色 |
| --- | --- | --- | --- |
| 用户管理 | AdminUsersPage | `GET /admin/users/`（status/role/page 筛选）、`PATCH /admin/users/{account_id}/`（改 role / account_status） | super_admin（角色/封禁），具体以后端为准 |
| 用户审核 | AdminReviewPage | `GET /admin/users/review/`（待审核列表）、`POST /admin/users/{account_id}/review-action/`（action + reason） | 审核权限角色 |
| 内容管理 | AdminContentsPage | 动态 `GET /admin/contents/posts/` + hide/delete；评论 `GET /admin/contents/comments/` + hide/delete；照片 `GET /admin/contents/photos/` + hide；相册 `GET /admin/contents/albums/` + hide | moderator+ |
| 活动管理 | AdminActivitiesPage | `GET /admin/activities/`、`POST /admin/activities/{id}/update-status/`、`POST /admin/activities/{id}/delete/`（reason） | 活动删除限 super_admin |
| 举报处理 | AdminReportsPage | `GET /admin/reports/`（status/page）、`POST /admin/reports/{id}/handle/`（action_type + reason） | moderator+ |
| 操作日志 | AdminAuditLogsPage | 审计日志查询接口（见 openapi.yaml） | super_admin |

### 关键数据与动作

- 内容管理项 AdminContentItem 字段随类型不同（author_name/uploader_name/creator_name、content/caption/title/album_title 等），按返回字段渲染。
- 用户审核动作（review-action）：通过、拒绝、需补充资料、限制、封禁等，提交时带 action 与可选 reason。
- 举报处理动作（MODERATION_ACTIONS）：ignore 忽略、hide_content 隐藏内容、delete_content 删除内容、request_revision 要求修改、warn_user 警告用户、restrict_user 限制用户、ban_user 封禁用户。处理时带 action_type + reason。
- 管理操作均会在后端写操作日志；移动端无需自己记日志，只需正确调用接口并刷新列表。
- 管理类接口的具体最低角色以后端 403 为最终判断；UI 层按上表展示，越权由后端拦截。

### 角色驱动的 App 内模块区分（落地要点）

- 普通同学（classmate）：不展示任何"管理"入口与管理页面。
- 管理会员（moderator）：展示治理类入口（举报处理、内容管理、活动状态管理等），不展示用户审核/角色分配/操作日志/活动删除等超级管理员专属能力。
- 超级管理员（super_admin）：展示全部管理能力。
- 入口可见性由当前用户 role 驱动，进入页面后仍以接口返回为准（防止本地状态过期）。

# 七、实时刷新机制（前台自适应轮询）

## 总体方案（已确认）

第一版采用"前台自适应短轮询"，不做 SSE 长连接，不做离线推送。SSE 作为后续可选升级项预留。

## 后端接口

- 增量补拉：`GET /events/since/?cursor=N`，返回 `{ results: RealtimeEvent[], latest_cursor: number }`。
- RealtimeEvent：id、type、target_type、target_id、payload、created_at。
- （预留，第一版不接）SSE 流：`GET /events/stream/?cursor=N`。

## 事件类型（RealtimeEventType）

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

## 客户端实现要求

1. cursor 管理：本地持久化 last_event_id（cursor）。每次拉取用当前 cursor 请求 events/since，把返回事件分发后，将 cursor 更新为 max(已处理 id, latest_cursor)。新设备/首次登录从 0 或当前最大值起步（建议登录后先取一次 latest_cursor 作为基线，避免一次性灌入历史事件）。
2. 仅前台 + 可见时轮询：
   - 仅当 App 处于前台（resumed）时轮询。
   - 轮询间隔默认 5 秒（做成可配置常量）。
   - App 切到后台（paused/inactive）立即停止轮询。
   - 回到前台立即补拉一次 events/since，再恢复定时轮询。
   - 监听 Flutter 的 `WidgetsBindingObserver` 生命周期实现上述切换。
3. 仅在满足"已认证 + 审核通过 + 账号正常"时才启动轮询（对齐 Web 的 canUseRealtime）。
4. 事件分发：用一个全局事件总线/StreamController 广播事件，各页面订阅自己关心的事件类型，做局部刷新：
   - 通知未读角标：监听 notification.created / notification.read，刷新 unread-count。
   - 动态详情页：监听 post.updated（target_id == 当前动态）与 comment.created（payload.post_id == 当前动态），刷新内容/评论。
   - 活动详情页：监听 activity.updated（target_id == 当前活动）。
   - 列表页：可在收到相关 created 事件时提示"有新内容"或自动刷新（避免打断用户滚动，建议轻量提示）。
5. 网络错误容错：单次轮询失败静默忽略，下次 tick 或回前台时自然恢复，不要弹错误。
6. 限流自保：轮询间隔不得低于约定值，避免触发后端 sse/anon 限流。

## SSE 升级预留（第一版不实现，仅设计）

- 抽象一个 RealtimeService 接口，轮询是其默认实现；未来可加 SSE 实现（用 dio/http 读取 text/event-stream，解析 `data:` 行），通过配置开关切换。
- 数据契约不变（仍用同样的 RealtimeEvent 与 cursor），保证升级时业务层无感。

## 离线推送预留（第一版不实现，仅设计）

- 文档明确：第一版不接 FCM/APNs。
- 预留设计：未来需要后端提供 device token 上报接口（登录后上报、退出登录注销），并在服务端事件触发时下发推送。客户端预留一个"通知服务"占位模块，第一版只用前台轮询填充。

# 八、UI 与主题规范（对齐 Web）

## 配色

Web 端为浅色主题，移动端沿用：

| 用途 | 颜色 | 说明 |
| --- | --- | --- |
| 页面背景 | `#F5F7FB` | 浅灰蓝底 |
| 卡片/容器背景 | `#FFFFFF` | 白色卡片 + 圆角 + 轻阴影 |
| 主文字 | `#1F2937` | 深灰 |
| 次要文字/说明 | `#6B7280` | 中灰（muted） |
| 更浅辅助文字 | `#9CA3AF` | 时间戳等 |
| 主色（主按钮/链接） | `#2563EB` | 蓝色 |
| 分隔线/边框 | `#E5E7EB` | 浅灰边框 |
| 管理后台侧栏底色 | `#1F2937` | 深色侧栏 + 白字（管理区视觉区分） |
| 危险/删除 | 红色系 | 删除、封禁等操作 |
| 成功/进行中标签 | 绿色系 | 如活动 open |
| 警告标签 | 橙/黄色系 | 如投票类型 |

卡片规范：白底、圆角约 12-16、轻微阴影（对齐 Web 的 page-card：border-radius 16、阴影 `0 16px 40px rgba(15,23,42,0.08)`）。移动端可适当减小内边距与圆角。

## 字体

- 中文优先 PingFang SC / Microsoft YaHei，英文/数字 Inter 或系统默认。Flutter 端用系统默认中文字体即可，必要时可打包 Inter 用于数字/英文。

## 标签色映射（对齐 Web）

- 活动类型：gathering 绿（success）、voting 橙（warning）、info 灰（chain）。
- 活动状态：open 绿、closed 灰、finished 默认、cancelled 红（danger）。
- 动态置顶：红色"置顶"标签。

## 组件复用

- UserAvatar：圆形头像，无头像时显示灰底人形占位 SVG（对齐 Web 的 fallback）。背景 `#E5E7EB`，图标色 `#6B7280`。
- ReportButton：见 6.9，复用组件。
- 空状态、加载骨架（list skeleton）、下拉刷新、上拉加载更多统一封装。
- 时间格式：列表用相对/简短格式（如"6月20日 14:30"），对齐 Web 的 `zh-CN` 短格式（月、日、时、分）。

## 导航结构建议

- 普通用户：底部导航（如 首页/动态、活动、相册、生日、我的）+ 顶部入口（通知角标、通讯录、公告）。具体分配可按移动端习惯重组，但需覆盖 Web 的全部入口：活动、相册、公告、生日、通讯录、系统通知、个人资料、退出。
- 管理用户：额外提供"管理"入口（独立区域，深色风格区分），内含用户管理、用户审核、内容管理、活动管理、举报处理、操作日志。
- 退出登录入口放在"我的"/用户菜单。

# 九、开屏页（Splash，复刻 Web 效果）

## 需求（已确认）

- 每次冷启动 App 都展示开屏页（不是只首次）。
- 复刻 Web 开屏视觉：深色渐变背景 + 校徽 emoji（🏫）浮动动画 + 标题逐字淡入 + 副标题 + 提示文案。
- 默认就播放入场音频（intro 音频），音频播放结束自动进入应用；用户点击任意位置可跳过（停止音频并进入）。
- 开屏结束后的落点：按鉴权规则决定（已登录且 approved+normal 进首页，未登录进登录/首页路由后由守卫处理，待审核进审核状态页）。

## 视觉细节（对齐 Web SplashPage）

- 背景：深色渐变 `linear-gradient(135deg, #0F172A 0%, #1A2332 40%, #1E3A5F 100%)`，叠加微弱的径向高光（金色/蓝色）与极淡扫描线纹理。
- 标题文案：当前 Web 写死为"松滋一中2010届高三4班社区"。移动端建议把班级标题做成可配置常量（便于复用），默认值与 Web 一致。
- 标题色 `#F1F5F9`，字间距略宽，带轻微金色文字阴影；逐字淡入（每字延迟约 80ms，位移 + 模糊渐入）。
- 副标题："同窗岁月 · 青春再续"，字间距宽，延迟淡入。
- 提示文案：未开始播放时"点击任意位置开始"；播放中"点击任意位置跳过"。底部提示做轻微呼吸（透明度脉冲）动画。
- 图标 🏫 上下浮动循环动画。

## 音频处理（移动端要点）

- 音频文件随 App 打包为 asset（对应 Web 的 `intro.wav`，从 `frontend/public/intro.wav` 取源；如体积大可转码为 mp3/aac 以减小包体）。
- 移动端音频自动播放限制比浏览器宽松，但仍需处理：
  - App 启动即尝试播放；若播放失败（静音模式、权限等），不阻塞，仍按计时或点击进入。
  - 遵守系统静音键/媒体音量；不要强制最大音量。
  - 用户点击跳过时立即 stop 音频并 dispose。
- 资源释放：离开开屏页务必停止并释放音频播放器，避免泄漏。

# 十、隐私、安全与合规约束（移动端必须遵守）

直接继承白皮书与 AGENTS.md，移动端落地时强约束：

1. 全站登录访问：未登录只能见登录/注册/社区公约/开屏；未审核通过不得访问任何内部内容。
2. 联系方式默认不公开，按对方可见范围由后端返回；客户端不得猜测或绕过，null 即显示"未公开"。
3. 生日只展示月份，绝不出现年份/具体日期输入或展示。
4. 匿名/展示身份：动态、评论、照片说明、生日祝福为真实姓名/昵称二选一展示；后台始终保留真实作者，客户端不得尝试还原他人真实身份（普通接口本就不返回）。
5. 活动实名：报名、投票、接龙、发起一律实名，UI 明确提示。
6. 禁止实现私信、小群、群聊、临时讨论组、点对点聊天。通知中心仅为系统通知，不可演变为聊天。
7. token 安全：access/refresh 存安全存储，不写日志、不打印；退出登录彻底清除。
8. 日志脱敏：不在客户端日志记录明文密码、token、完整手机号/微信号/邮箱、审核材料。
9. 媒体不公开直链：图片走签名 URL，过期重取，不缓存当作永久地址。
10. 上传校验：图片大小/类型/数量做客户端预校验，最终以后端为准；超限给友好提示。
11. 防重复提交与限流自保：按钮 loading、防抖、轮询间隔不低于约定值。
12. 越权以后端为准：客户端隐藏入口只是体验优化，不是安全边界。

# 十一、开发推进建议（阶段顺序）

建议 AI 分阶段实现，每阶段可独立验证：

1. 工程脚手架 + 主题 + 路由守卫 + dio/JWT 拦截器 + secure storage + 配置（base url 可配）。
2. 开屏页（含音频）+ 登录/注册/社区公约 + 当前用户加载 + 审核状态页 + 鉴权落点。
3. 首页动态列表/详情/发布 + 两级评论回复 + 举报组件。
4. 活动（三类型）+ 公告 + 通讯录与个人资料（含联系方式可见范围、生日月份）。
5. 相册/照片/照片评论 + 生日祝福 + 系统通知中心 + 前台自适应轮询接入（未读角标、详情页刷新）。
6. 管理后台（按角色）：用户管理、用户审核、内容管理、活动管理、举报处理、操作日志。
7. 体验打磨：空状态、错误提示、权限提示、隐私提示、移动端卡片化表格、下拉/上拉刷新、骨架屏。
8. 联调与验收：覆盖权限矩阵、隐私规则、实名/匿名展示、生日最小展示、各模块 CRUD 与举报治理闭环。

每个模块开发完成后，应对照 openapi.yaml 核对接口字段，并验证：路由守卫、角色可见性、错误码处理、签名图片加载、轮询前后台切换。

# 十二、未来拓展方向（仅记录，第一版不做）

- SSE 实时长连接（已预留 RealtimeService 抽象与 events/stream 接口）。
- 离线推送 FCM/APNs（需后端 device token 上报接口 + 服务端事件下发 + 厂商通道适配）。
- 修改密码 / 找回密码（当前 API 未提供对应端点，需后端先补接口，客户端再接入）。
- 内容搜索与归档、数据导出与纪念册等白皮书"未来拓展方向"。

# 十三、给 AI 编码者的使用提示

1. 本文档 + `docs/api/openapi.yaml` 是开发的两份核心输入。本文档定义"做什么、怎么交互、什么规则"，OpenAPI 定义"调哪个接口、字段是什么"。
2. 字段名、类型、可空性、枚举值一律以 openapi.yaml 为准；本文档给出的字段是为说明交互，若与 schema 有出入，以 schema 为准并据实调整。
3. 所有"展示文案"优先用接口返回的 `*_display` 字段，而不是在客户端硬编码中文映射（枚举本地映射仅作兜底）。
4. 凡涉及权限、隐私、可见性、删除权的判断，客户端只做体验层隐藏，真正裁决以后端返回为准。
5. 遇到 openapi.yaml 中存在但本文档未展开的接口/字段，按 schema 语义实现；遇到本文档要求但 schema 中找不到的端点（如修改密码），先标记为"待后端提供"，不要伪造接口。
6. 严禁实现任何形式的私信/聊天；严禁出现生日年份/日期；严禁向普通用户暴露他人真实身份或敏感信息。
