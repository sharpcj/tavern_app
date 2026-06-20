文章标题：移动端开发需求 · 03 首页动态与评论

> 模块：动态列表（登录后首页）、动态发布、动态详情与两级评论回复。源码依据：`PostListPage.vue`、`PostCreatePage.vue`、`PostDetailPage.vue`、`api/posts.ts`、`components/AnnouncementBanner.vue`。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 动态列表（首页） | /home | 需登录 + 审核通过 |
| 发布动态 | /posts/create | 需登录 + 审核通过 |
| 动态详情 | /posts/:id | 需登录 + 审核通过 |

# 二、数据模型

## PostListItem（GET /v1/posts/ 的 results）

```
id: number
display_name: string       // 按发布时 display_mode 决定展示真实姓名或昵称
content: string
images: string[]           // 图片可访问 URL 数组
category: string
category_display: string
is_pinned: boolean
comment_count: number
created_at: string
updated_at: string
```

## PostDetail（GET /v1/posts/{id}/）

```
id: number
author_id: string          // 作者 account_id，用于判断"是否本人"
author_real_name: string
display_name: string
content: string
images: string[]
category: string
category_display: string
display_mode: string       // real_name / nickname
is_pinned: boolean
created_at: string
updated_at: string
```

## CommentItem（GET /v1/posts/{id}/comments/ 的 results）

```
id: number
author_id: string
author_real_name: string
display_name: string
content: string
display_mode: string
parent: number | null
replies: CommentReply[]
created_at: string
```

## CommentReply

```
id: number
author_id: string
author_real_name: string
display_name: string
content: string
display_mode: string
parent: number | null
reply_to: number | null
reply_to_display_name: string   // "回复 某某" 的某某
created_at: string
```

## 分类枚举（POST_CATEGORIES，固定 8 项）

```
life       生活近况
old_photos 老照片
reunion    同学聚会
teacher    老师相关
work_city  工作与城市
family     家庭与成长
help       求助与互助
chat       闲聊
```

# 三、接口

- 列表：`GET /v1/posts/`，参数 category、page、page_size。
- 详情：`GET /v1/posts/{id}/`。
- 发布：`POST /v1/posts/`（multipart：content、category、display_mode、uploaded_images 多次 append）。
- 编辑：`PATCH /v1/posts/{id}/`（同样 multipart，Web 编辑仅改 content）。
- 删除动态：`DELETE /v1/posts/{id}/`。
- 评论列表：`GET /v1/posts/{id}/comments/`（取 results）。
- 发评论：`POST /v1/posts/{id}/comments/`，body `{ content, display_mode }`。
- 回复评论：`POST /v1/comments/{commentId}/replies/`，body `{ content, display_mode }`。
- 删除评论/回复：`DELETE /v1/comments/{commentId}/`。

# 四、动态列表页（对齐 PostListPage）

- 顶部：公告横幅（AnnouncementBanner，见下）+ 标题"班级动态" + "发布动态"按钮（跳 /posts/create）。
- 分类筛选：单选按钮组，"全部"(空) + 8 个分类（用 category 的 label）。切换即重新加载（回到第 1 页逻辑由 loadPosts 处理）。
- 列表卡片（点击进 /posts/{id}）：
  - 头部：置顶标签（is_pinned，红色"置顶"）+ 作者(display_name) + 时间 + 分类标签(category_display, info 灰)。
  - 内容：截断到 200 字（超出加"..."）。
  - 图片：最多展示前 3 张缩略图。
  - 底部："N 条评论"。
- 空状态："还没有动态，来发布第一条吧"。
- 分页 page_size=20。

## 新动态提示条（重要交互，对齐 Web pendingNewPostCount 逻辑）

监听实时事件：

- `post.created`：若事件 payload.author_account_id == 当前用户 account_id（自己发的）→ 直接刷新到第 1 页（静默 refreshNewPosts）；否则 → pendingNewPostCount + 1，顶部显示成功提示条"有 N 条新动态，点击刷新查看"，点击后回到第 1 页刷新并清零。
- `post.updated` 或 `comment.created`：静默重新加载当前页（不弹提示条）。

切换分类或翻页时 pendingNewPostCount 清零。

# 五、公告横幅组件（对齐 AnnouncementBanner）

仅在动态列表页顶部展示。逻辑：

- 加载 `GET /v1/announcements/?page=1&page_size=50`，本地按 created_at 降序排序后取前 3 条展示。
- 黄色横幅（背景 #FFFBEB，边框 #FBBF24）。标题"最新公告" + "查看全部"（去 /announcements）。
- 每条：标签（is_pinned ? "置顶"红 : "公告"灰）+ 标题 + （require_read_confirm 且未读时）"待确认"橙标签。点击进 `/announcements/{id}`。
- 监听 `announcement.created` / `notification.created` 事件时重新加载。
- 无公告时整个横幅不显示。

# 六、发布动态页（对齐 PostCreatePage）

- 内容（content）：多行文本，必填（提示"请输入内容"），placeholder"分享你的近况、回忆或想法..."。
- 图片（选填）：多选；**仅允许 image/jpeg、image/png、image/gif、image/webp**；单张 ≤ 10 MB（客户端校验类型，大小最终由后端校验）；非法类型提示"{文件名} 不是支持的图片格式"；已选图片以可移除标签列表展示。提示文案"可一次选择多张图片，仅支持 JPG、PNG、GIF、WebP，单张不超过 10 MB。"
- 分类（category）：下拉，必填（提示"请选择分类"），默认 `chat`。
- 展示身份（display_mode）：单选 真实姓名(real_name) / 昵称(nickname)，默认 real_name。
- 提交：`POST /v1/posts/` multipart。成功提示"发布成功"跳 /home；失败提示"发布失败，请确认图片格式正确且单张不超过 10 MB"。

# 七、动态详情页（对齐 PostDetailPage）

加载：`GET /posts/{id}` + `GET /posts/{id}/comments/`（骨架屏）。判断 isAuthor = post.author_id == 当前用户 account_id。

## 动态主体

- 头部：置顶标签 + 标题"{display_name} 的动态" + 分类标签 + 时间 +（作者本人）"编辑""删除" + 举报按钮（ReportButton target_type=post）。
- 编辑：点"编辑"内联出现文本框（预填 content），保存调 `PATCH /posts/{id}` 仅传 content，成功提示"已保存"；失败"保存失败"。
- 删除：二次确认"确定删除这条动态？"，调 `DELETE /posts/{id}`，成功"已删除"跳 /home。
- 正文：保留换行（white-space: pre-wrap）。
- 图片：依次展示（最大宽 100%、最大高 400）。

## 评论区（两级扁平回复模型，务必精确复刻）

模型说明：视觉两层 = 顶层评论 + 其 replies 列表。但**可对任意一条（顶层评论或某条回复）点"回复"**，新回复仍归入同一顶层评论的 replies 中，并用 reply_to_display_name 标注"回复 某某"。不做无限层级缩进。

- 标题"评论 (N)"（N=comments.length）。
- 发评论框：多行文本 + 展示身份单选(real_name/nickname) + "发表"按钮。空内容不提交。提交调 `POST /posts/{id}/comments/`，成功后重新拉评论列表。
- 评论项：
  - 头部：作者(display_name) + 时间 +（本人）"删除" + 举报(ReportButton target_type=comment) + "回复"。
  - 内容。
  - 点"回复"在该评论下出现回复框（带 placeholder"回复 {目标名}..."）+ 展示身份单选 + "回复"/"取消"。提交调 `POST /v1/comments/{该评论id}/replies/`。
  - replies 列表（左侧缩进 + 竖线）：每条回复展示 作者 + （有 reply_to_display_name 则）"回复 X" + 时间 +（本人）"删除" + 举报(target_type=comment) + "回复" + 内容；对回复点"回复"时调 `POST /v1/comments/{该回复id}/replies/`。
- 展示身份单选（commentMode）在评论框和回复框共用同一状态，默认 real_name。
- 删除评论/回复：二次确认"确定删除这条评论？"，调 `DELETE /v1/comments/{id}/`，成功"已删除"后重新拉列表。仅作者本人(author_id==当前account_id)显示删除。
- 空评论提示"暂无评论"。

# 八、订阅的实时事件

- 列表页：post.created（新动态提示条 / 自己的直接刷新）、post.updated、comment.created（静默刷新）。
- 详情页：`post.updated`（target_id==当前动态id → 重新加载）、`comment.created`（payload.post_id==当前动态id → 重新加载）。

# 九、本模块红线

- display_mode 仅 real_name / nickname 二选一，不做匿名。
- 删除/编辑权限：仅作者本人可见入口；后端最终裁决。
- 图片类型白名单与 10MB 限制需在客户端先校验。
- 评论回复务必采用"两级扁平 + reply_to 标注"模型，不要做成多级树。
