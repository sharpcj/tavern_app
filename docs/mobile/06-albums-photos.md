文章标题：移动端开发需求 · 06 相册与照片

> 模块：相册列表、创建相册、相册详情（照片墙 + 上传照片）、照片详情（含照片评论两级回复 + 上一张/下一张）。源码依据：`AlbumListPage.vue`、`AlbumCreatePage.vue`、`AlbumDetailPage.vue`、`PhotoDetailPage.vue`、`api/albums.ts`。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 相册列表 | /albums | 需登录 + 审核通过 |
| 创建相册 | /albums/create | 需登录 + 审核通过 |
| 相册详情 | /albums/:id | 需登录 + 审核通过 |
| 照片详情 | /photos/:id | 需登录 + 审核通过 |

# 二、数据模型

## AlbumListItem（GET /v1/albums/）

```
id, title, description
category, category_display
creator_name
activity: number | null    // 关联活动 id
cover_url: string | null
photo_count: number
created_at
```

## AlbumDetail（GET /v1/albums/{id}/）

继承 AlbumListItem，额外：`photos: PhotoListItem[]`、`updated_at`。

## PhotoListItem

```
id, album: number
display_name
caption: string
display_mode: string
image_url: string
comment_count: number
created_at
```

## PhotoDetail（GET /v1/photos/{id}/）

继承 PhotoListItem，额外：`comments: PhotoComment[]`。

## PhotoComment / PhotoCommentReply

结构与动态评论一致（见 03-posts.md）：含 author_id、author_real_name、display_name、content、display_mode、parent、replies、reply_to、reply_to_display_name、created_at。

## AlbumPayload（POST /v1/albums/）

```
title: string
description: string
category: string
activity?: number | null
```

## 相册分类（ALBUM_CATEGORIES，固定 6 项）

```
campus          高中校园
graduation      毕业照
teacher         老师合影
gathering       聚会照片
classmate_life  同学近况
memory          班级纪念
```

# 三、接口

- 相册列表：`GET /v1/albums/`，参数 category、activity、page、page_size。
- 创建相册：`POST /v1/albums/`。
- 相册详情：`GET /v1/albums/{id}/`。
- 删除相册：`DELETE /v1/albums/{id}/`。
- 上传照片：`POST /v1/albums/{albumId}/photos/`（multipart：image(File)、caption、display_mode）。
- 照片详情：`GET /v1/photos/{id}/`。
- 删除照片：`DELETE /v1/photos/{id}/delete/`。
- 照片评论：`POST /v1/photos/{photoId}/comments/`，`{ content, display_mode }`。
- 回复照片评论：`POST /v1/photo-comments/{commentId}/replies/`，`{ content, display_mode }`。
- 删除照片评论：`DELETE /v1/photo-comments/{id}/`。

# 四、相册列表页（对齐 AlbumListPage）

- 头部：标题"班级相册" + "创建相册"按钮。
- 分类筛选：单选 全部(空) + 6 个分类。切换即重新加载。
- 网格卡片（点击进 /albums/{id}）：封面（cover_url，无则"暂无照片"占位）+ 分类标签 + 标题 + 说明（截断 40 字，空则"暂无说明"）+ "N 张照片 · 创建人"。
- 空状态"暂无相册"。分页 page_size=20。

# 五、创建相册页（对齐 AlbumCreatePage）

页面说明"相册内容仅对审核通过的同学开放。上传涉及他人的照片前，请尊重当事人的感受。"

字段：标题（必填）、分类（必填，下拉，默认 memory）、说明（多行，选填）、关联活动 ID（activity，数字，选填）。

提交 `POST /v1/albums/`（activity 无则传 null），成功"相册已创建"跳 `/albums/{album.id}`。

# 六、相册详情页（对齐 AlbumDetailPage）

加载 `GET /albums/{id}`（骨架屏）。

- 头部：分类标签 + 标题 + "创建人：X · N 张照片" + "上传照片"按钮。
- 说明（description，空则"暂无说明"）。
- 照片网格（点击进 /photos/{photo.id}）：图片 + 说明（caption，空则"暂无说明"）。空相册显示"这个相册还没有照片"。
- 上传照片弹窗：
  - 图片选择（单张）：仅 JPG/PNG/GIF/WebP；非法类型提示"只能上传 JPG、PNG、GIF 或 WebP 图片"；提示文案"仅支持 JPG、PNG、GIF、WebP 图片，单张不超过 10 MB。"
  - 说明（caption，多行）。
  - 展示身份（display_mode）：单选 真实姓名/昵称，默认 real_name。
  - 未选图片点上传提示"请先选择图片"。提交 `POST /albums/{id}/photos/`，成功"照片已上传"关闭弹窗并刷新；失败"上传失败，请确认文件是有效图片且不超过 10 MB"。
- 实时：收到 `album.photo.created` 且 payload.album_id==当前相册id → 静默刷新。

# 七、照片详情页（对齐 PhotoDetailPage）

加载：`GET /photos/{id}` 得 photo，再 `GET /albums/{photo.album}/` 得同相册 photos 用于上一张/下一张导航。route 参数变化时重新加载。

## 照片主体

- 顶部工具条：上一张（无则禁用，文案"已是第一张"）+ 位置"N / M" + 下一张（无则禁用，"已是最后一张"）。点击切换跳 `/photos/{相邻照片id}`。
- 大图（image_url，contain，最大高 70vh）。
- 说明（caption，空"暂无说明"）。
- "上传人：display_name · 时间"。
- 举报按钮（ReportButton target_type=photo）。

## 照片评论区（两级扁平回复，逻辑同动态评论）

- 标题"评论"。发评论：内容(多行) + 展示身份单选(默认 real_name) + "发表评论"。空内容提示"请输入评论内容"。提交 `POST /photos/{id}/comments/`，成功"评论已发布"并刷新。
- 评论项：作者 + 时间 +（本人）删除 + 举报(target_type=photo_comment) + 回复 + 内容。
- 回复任意评论/回复：回复框（placeholder"回复 X..."）+ 展示身份单选 + 回复/取消；提交 `POST /photo-comments/{该条id}/replies/`，刷新。
- replies 列表：作者 + （reply_to_display_name 则）"回复 X" + 时间 +（本人）删除 + 举报 + 回复 + 内容。
- 删除评论/回复：二次确认"确定删除这条评论？"，调 `DELETE /photo-comments/{id}/`，成功"已删除"刷新。仅作者本人显示删除。
- 空评论"暂无评论"。
- 实时：`photo.comment.created`（payload.photo_id==当前照片id）→ 刷新；`album.photo.created`（payload.album_id==当前照片所属相册）→ 刷新（更新导航列表）。

# 八、订阅的实时事件

- 相册详情：`album.photo.created`（本相册）。
- 照片详情：`photo.comment.created`（本照片）、`album.photo.created`（本相册）。

# 九、本模块红线

- display_mode 仅 real_name / nickname。
- 上传照片类型白名单 + 10MB（客户端预校验，后端最终校验）。
- 照片评论用两级扁平 + reply_to 模型（同动态）。
- 删除权限：照片评论作者本人可删；照片删除接口 `/photos/{id}/delete/` 权限以后端为准。
- 注意接口差异：删除相册是 `DELETE /albums/{id}/`，删除照片是 `DELETE /photos/{id}/delete/`，删除照片评论是 `DELETE /photo-comments/{id}/`，回复照片评论是 `/photo-comments/{id}/replies/`（与动态评论的 `/comments/...` 路径不同，勿混用）。
