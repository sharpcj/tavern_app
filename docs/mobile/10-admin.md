文章标题：移动端开发需求 · 10 管理后台

> 模块：管理后台，按角色展示。含用户管理、用户审核、内容管理、活动管理、举报处理、操作日志。源码依据：`AdminLayout.vue`、`AdminUsersPage.vue`、`AdminReviewPage.vue`、`AdminContentsPage.vue`、`AdminActivitiesPage.vue`、`AdminReportsPage.vue`、`AdminAuditLogsPage.vue`、`api/admin.ts`、`api/reports.ts`。通用约定见 `00-foundation.md`。

# 一、定位与角色区分

管理后台整体守卫：需登录 + 审核通过 + 管理权限（moderator 或 super_admin）。App 内提供独立"管理"区（深色风格，对齐 Web AdminLayout 深色侧栏 #1F2937 白字），仅 moderator+ 可见入口。

角色驱动可见性：

- classmate：完全不展示管理入口与管理页面。
- moderator：展示治理类（举报处理、内容管理、活动管理等）。
- super_admin：展示全部（含用户角色/封禁、用户审核、操作日志、活动删除）。

每个管理接口的最低角色以后端 403 为最终裁决；UI 按上述展示，越权由后端拦截。Web 入口可见性仅用 isModeratorOrAbove 控制是否展示"管理"，进入后各页未再细分角色——移动端建议按下表标注的"建议最低角色"控制菜单项可见性，但不要在客户端做硬性权限拒绝（交给后端）。

# 二、菜单（对齐 AdminLayout）

| 菜单 | 路由 | 页面 | 建议最低角色 |
| --- | --- | --- | --- |
| 用户管理 | /admin/users | AdminUsersPage | super_admin |
| 用户审核 | /admin/users/review | AdminReviewPage | super_admin |
| 内容管理 | /admin/contents | AdminContentsPage | moderator |
| 活动管理 | /admin/activities | AdminActivitiesPage | moderator（删除建议 super_admin） |
| 举报处理 | /admin/reports | AdminReportsPage | moderator |
| 操作日志 | /admin/audit-logs | AdminAuditLogsPage | super_admin |

进入 /admin 默认重定向 /admin/users。底部"返回前台"回 /home。

# 三、数据模型（api/admin.ts）

## AdminUser

```
id, account_id, email, real_name, high_school, high_school_class, nickname
role, role_display
review_status, review_status_display
account_status, account_status_display
review_note, review_message
reviewed_by: number | null
reviewed_at: string | null
date_joined
```

## AdminContentItem（字段随内容类型不同，按存在的字段渲染）

```
id
author_name? / uploader_name? / creator_name?
content? / caption? / title? / album_title?
status
created_at
```

## AdminActivityItem

```
id, title, activity_type, initiator_name, status, created_at
```

## ReportItem（api/reports.ts）

```
id, reporter_name
target_type, object_id, target_label
reason, reason_display
description
status, status_display
handled_by_name: string | null
handled_at: string | null
handle_note
created_at
```

## AuditLogItem（操作日志，Web 内联定义）

```
id, actor_name, action
target_type: string | null
target_object_id: number | null
reason
created_at
```

# 四、用户管理（对齐 AdminUsersPage）

- 接口：列表 `GET /v1/admin/users/`（参数 status、role、page）；更新 `PATCH /v1/admin/users/{account_id}/`（body `{ role?, account_status? }`）。
- 筛选：账号状态（normal 正常 / restricted 已限制 / banned 已封禁）；角色（classmate 普通同学 / moderator 管理会员 / super_admin 超级管理员）。
- 列表（表格/卡片）：姓名、邮箱、角色(role_display)、状态(account_status_display)、审核(review_status_display)、操作"编辑"。
- 编辑弹窗：角色下拉（classmate/moderator/super_admin）+ 账号状态下拉（normal/restricted/banned）。保存调 `PATCH /admin/users/{account_id}/`，成功"已保存"刷新。

# 五、用户审核（对齐 AdminReviewPage）

- 接口：待审核列表 `GET /v1/admin/users/review/`；审核动作 `POST /v1/admin/users/{account_id}/review-action/`（body `{ action, reason? }`）。
- 列表：姓名、邮箱、高中(high_school)、班级(high_school_class)、补充信息(extra_info)、审核状态(review_status_display)、操作。
- 操作三按钮（action 值）：通过(`approve`，绿) / 拒绝(`reject`，红) / 补充资料(`need_more_info`，橙)。点击调审核动作，成功"审核完成"刷新；失败"操作失败"。
- （可选）移动端可在拒绝/补充资料时弹输入框填 reason 传给后端（后端支持 reason 可选）。

# 六、内容管理（对齐 AdminContentsPage）

- Tab：动态(posts) / 评论(comments) / 照片(photos) / 相册(albums)。切 tab 加载对应列表。
- 接口：
  - 动态 `GET /v1/admin/contents/posts/`；隐藏 `POST /v1/admin/contents/posts/{id}/hide/`；删除 `POST /v1/admin/contents/posts/{id}/delete/`。
  - 评论 `GET /v1/admin/contents/comments/`；隐藏 `.../{id}/hide/`；删除 `.../{id}/delete/`。
  - 照片 `GET /v1/admin/contents/photos/`；隐藏 `.../{id}/hide/`（**无删除**）。
  - 相册 `GET /v1/admin/contents/albums/`；隐藏 `.../{id}/hide/`（**无删除**）。
- 列表列：ID、作者（author_name || uploader_name || creator_name）、内容（content || caption || title）、状态(status)、操作。
- 操作：
  - 动态/评论：可"隐藏"(warning) + "删除"(danger)。
  - 照片/相册：只"隐藏"（当前 Web 删除仅对 posts/comments 生效；photos/albums 不提供删除按钮）。
- 隐藏二次确认"确定隐藏？"；删除二次确认"确定删除？此操作不可撤销。"。操作成功刷新当前 tab。

# 七、活动管理（对齐 AdminActivitiesPage）

- 接口：列表 `GET /v1/admin/activities/`（参数 status、page）；改状态 `POST /v1/admin/activities/{id}/update-status/`（body `{ status }`）；删除 `POST /v1/admin/activities/{id}/delete/`（body `{ reason }`）。
- 状态筛选/可改状态枚举：preparing 筹备中 / open 报名中 / closed 已截止 / finished 已结束 / cancelled 已取消。
- 列表：ID、标题、发起人、状态、操作（状态下拉直接改 + "删除"）。
- 改状态：选择新状态即调 update-status，成功"状态已更新"；失败"操作失败"。
- 删除：二次确认"确定删除此活动？"，调 delete 传 reason（Web 固定传"管理员删除"，移动端可让管理员填写原因，缺省可用"管理员删除"），成功"已删除"刷新。
- 注意：删除活动是管理员专属（发起人不可删），建议限 super_admin 可见删除按钮。

# 八、举报处理（对齐 AdminReportsPage）

- 接口：列表 `GET /v1/admin/reports/`（参数 status、page、page_size）；处理 `POST /v1/admin/reports/{id}/handle/`（body `{ action_type, reason }`）。
- 状态筛选：全部(空) / 待处理(pending) / 已处理(resolved) / 已忽略(ignored)。默认进入显示 pending。
- 列表：ID、举报人(reporter_name)、对象(target_type)、内容摘要(target_label)、原因(reason_display)、状态(status_display)、操作"处理"（status 为 resolved/ignored 时禁用）。
- 处理弹窗：展示 举报对象"{target_type} #{object_id}"、内容摘要(target_label)、举报说明(description，空"无")；表单：处理动作下拉(MODERATION_ACTIONS) + 处理说明(reason，多行)。
- 处理动作（MODERATION_ACTIONS，action_type 值）：
  ```
  ignore           忽略举报
  hide_content     隐藏内容
  delete_content   删除内容
  request_revision 要求修改
  warn_user        警告用户
  restrict_user    限制用户
  ban_user         封禁用户
  ```
  默认 ignore。提交成功"举报已处理"刷新；列表 page_size=50。

# 九、操作日志（对齐 AdminAuditLogsPage）

- 接口：`GET /v1/admin/audit-logs/`（Web 取 `{ count, results }`）。
- 列表：ID、操作者(actor_name)、操作类型(action)、对象类型(target_type)、对象ID(target_object_id)、原因(reason)、时间(完整 `toLocaleString('zh-CN')`)。
- 只读列表（查询/查看），无操作动作。

# 十、移动端适配建议

- 表格类（用户、举报、活动、日志）在移动端改为卡片列表，避免横向滚动；操作按钮（编辑/处理/删除/状态切换）放卡片内。
- 管理区视觉与前台区分（深色头部/侧滑），强调"治理区"。

# 十一、本模块红线

- 所有管理操作以后端权限为准；客户端按建议角色控制入口可见性，但不得用客户端判断替代后端鉴权。
- 删除/隐藏/封禁等高危操作必须二次确认。
- 管理后台返回的敏感字段（review_note、举报记录、操作日志等）绝不可泄露到普通用户界面。
- 照片/相册当前只支持隐藏不支持删除，不要自造删除接口。
- 审核动作值为 approve / reject / need_more_info；举报处理动作值见上表；活动状态值为 preparing/open/closed/finished/cancelled——均不得改写。
