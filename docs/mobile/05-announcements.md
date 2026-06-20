文章标题：移动端开发需求 · 05 公告与置顶

> 模块：公告列表、公告详情、发布公告。源码依据：`AnnouncementListPage.vue`、`AnnouncementDetailPage.vue`、`AnnouncementCreatePage.vue`、`api/announcements.ts`。首页公告横幅见 `03-posts.md` 第五章。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 公告列表 | /announcements | 需登录 + 审核通过 |
| 公告详情 | /announcements/:id | 需登录 + 审核通过 |
| 发布公告 | /announcements/create | 需登录 + 审核通过 + **管理权限(moderator+)** |

# 二、数据模型

## AnnouncementListItem（GET /v1/announcements/）

```
id, title
publisher_name
is_pinned: boolean
require_read_confirm: boolean
expires_at: string | null
created_at
is_read: boolean
```

## AnnouncementDetail（GET /v1/announcements/{id}/）

继承列表项，额外：

```
content: string
pinned_at: string | null
status: string
updated_at
```

## AnnouncementPayload（POST/PATCH）

```
title: string
content: string
is_pinned: boolean
require_read_confirm: boolean
expires_at?: string | null    // ISO 或 null
status: 'published' | 'hidden'
```

# 三、接口

- 列表：`GET /v1/announcements/`，参数 page、page_size。
- 置顶列表：`GET /v1/announcements/pinned/`（首页/顶部置顶展示用）。
- 详情：`GET /v1/announcements/{id}/`。
- 发布：`POST /v1/announcements/`。
- 编辑：`PATCH /v1/announcements/{id}/`。
- 删除：`DELETE /v1/announcements/{id}/`。
- 确认已读：`POST /v1/announcements/{id}/read-confirm/`（返回更新后的 AnnouncementDetail）。

# 四、公告列表页（对齐 AnnouncementListPage）

- 头部：标题"公告" + （仅 moderator+）"发布公告"按钮。
- 列表卡片（点击进详情）：
  - 标签：置顶(is_pinned，红"置顶") + 已读确认状态（require_read_confirm 时：is_read ? 绿"已确认" : 橙"待确认"）。
  - 标题。
  - 元信息：发布人、发布时间、（expires_at 有则）"有效期至：…"。
- 空状态"暂无公告"。分页 page_size=20。
- 实时：收到 `announcement.created` 事件 → 回到第 1 页静默刷新。

# 五、公告详情页（对齐 AnnouncementDetailPage）

- 骨架屏加载。
- 头部：置顶标签 + 已读确认状态标签 + 标题 + "发布人：X · 发布时间：… （· 有效期至：…）"。
- 正文 content（保留换行）。
- 操作：当 `require_read_confirm && !is_read` 时显示"确认已读"按钮（调 `POST /announcements/{id}/read-confirm/`，成功提示"已确认阅读"，用返回值更新本地状态）；始终有"返回"按钮。

# 六、发布公告页（对齐 AnnouncementCreatePage，仅 moderator+）

页面说明"公告仅管理员和管理会员可发布，用于班级重要事项。"

字段：

- 标题（必填）、内容（必填，多行）。
- 状态（status）：单选 发布(published) / 隐藏(hidden)，默认 published。
- 置顶（is_pinned）：开关，默认 false。
- 需要已读确认（require_read_confirm）：开关，默认 false。
- 有效期至（expires_at）：datetime 选择，选填。

提交：把 expires_at 转 ISO（空则 null），调 `POST /v1/announcements/`，成功提示"公告已发布"跳转到新公告详情 `/announcements/{created.id}`。

# 七、订阅的实时事件

- 列表页：`announcement.created` → 刷新。
- 详情页：Web 未订阅（移动端保持一致）。

# 八、本模块红线

- 发布/编辑/删除公告仅 moderator+（前端隐藏入口 + 路由守卫，后端最终裁决）。
- expires_at 仅在用户选择后提交，转 ISO；未选为 null。
