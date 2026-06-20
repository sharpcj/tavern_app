文章标题：移动端开发需求 · 08 系统通知

> 模块：通知中心。源码依据：`NotificationsPage.vue`、`api/notifications.ts`、全局未读角标见 `00-foundation.md` 第八章。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 通知中心 | /notifications | 需登录 + 审核通过 |

全局：导航栏系统通知入口带未读角标。

# 二、数据模型

## NotificationItem（GET /v1/notifications/）

```
id: number
notification_type: string
notification_type_display: string
title: string
content: string
target_type: string | null
target_object_id: number | null
target_url: string | null     // 可直接用于站内跳转的相对路径
is_read: boolean
read_at: string | null
created_at: string
```

## 通知类型（notification_type，后端枚举 NotificationType）

```
review_result    审核结果
announcement     公告通知
comment_reply    评论回复
activity_status  活动状态
system           系统通知
```

# 三、接口

- 列表：`GET /v1/notifications/`，参数 unread（true 只看未读，Web 实现为传 'true' 或省略）、page。
- 未读数：`GET /v1/notifications/unread-count/` → `{ unread_count }`。
- 标记已读：`POST /v1/notifications/{id}/read/` → 返回更新后的 NotificationItem。
- 全部已读：`POST /v1/notifications/read-all/` → `{ updated: number }`。

# 四、页面交互（对齐 NotificationsPage）

- 头部：标题"通知中心" + 说明"这里只展示系统通知，不支持私信、回复或聊天。" + "全部已读"按钮（未读为 0 时禁用）。
- Tab：全部(all) / 未读(unread，标题带未读数 `未读 (N)`）。切换 tab 重新加载（unread tab 传 unread=true）。
- 加载：并行拉列表 + 未读数。
- 列表项：
  - 未读项高亮背景（#FFF7ED）。
  - 头部：已读/未读标签（未读红、已读灰）+ 标题 + 时间（右对齐，完整 `toLocaleString('zh-CN')`）。
  - 类型行：notification_type_display。
  - 内容：content。
  - 操作：未读时"标记已读"（调 `POST /{id}/read/`，成功"已标记为已读"刷新）；有 target_url 时"查看详情"。
  - 整项可点击（若有 target_url）：openNotification —— 未读则先标记已读（本地 is_read=true、未读数 -1），再 `router.push(target_url)`。
- 空状态"暂无通知"。
- "全部已读"：调 `POST /read-all/`，提示"已标记 {updated} 条通知"，刷新。
- 实时：收到 `notification.created` / `notification.read` → 静默重新加载。

# 五、跳转

target_url 为站内相对路径（如评论回复 → 动态详情、公告 → 公告详情、活动状态 → 活动详情）。移动端按该路径用 go_router 跳转；若 target_url 为空则该通知不可跳转，仅展示。

# 六、订阅的实时事件

- `notification.created`、`notification.read` → 刷新列表 + 未读数（全局角标也据此刷新，见 00-foundation 第八章）。

# 七、本模块红线

- 仅系统通知，绝不演变为私信/聊天/回复对话。
- 未读角标与列表的已读状态需与后端保持一致（标记后刷新）。
