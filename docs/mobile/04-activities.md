文章标题：移动端开发需求 · 04 活动模块

> 模块：活动列表、发起活动、活动详情（聚会报名 / 投票 / 接龙）。源码依据：`ActivityListPage.vue`、`ActivityCreatePage.vue`、`ActivityDetailPage.vue`、`api/activities.ts`。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 活动列表 | /activities | 需登录 + 审核通过 |
| 发起活动 | /activities/create | 需登录 + 审核通过 |
| 活动详情 | /activities/:id | 需登录 + 审核通过 |

# 二、数据模型

## ActivityListItem（GET /v1/activities/）

```
id, title
activity_type: 'gathering' | 'voting' | 'chain'
activity_type_display
initiator_name
status, status_display
location
start_time: string | null
deadline: string | null
signup_count: number
created_at
```

## ActivityDetail（GET /v1/activities/{id}/）

```
id, title
activity_type, activity_type_display
initiator_id: string      // 发起人 account_id
initiator_name
description
location
start_time: string | null
deadline: string | null
max_participants: number | null
allow_guests: boolean
contact_info: string
status, status_display
is_multi_choice: boolean
show_voter_names: boolean
allow_vote_change: boolean
vote_options: VoteOption[]        // { id, text, order }
signups: SignupItem[]             // { real_name, participant_count, bring_guests, note, created_at }
vote_results: VoteResult[]        // { option_id, text, count, voters? }
chain_records: ChainRecordItem[]  // { real_name, will_attend, participant_count, note, created_at }
created_at, updated_at
```

## ActivityCreatePayload（POST /v1/activities/）

```
title: string
activity_type: 'gathering' | 'voting' | 'chain'
description: string
location?: string
start_time?: string       // ISO 字符串
deadline?: string         // ISO 字符串
max_participants?: number
allow_guests?: boolean
contact_info?: string
is_multi_choice?: boolean
show_voter_names?: boolean
allow_vote_change?: boolean
vote_options?: string[]   // 投票选项文本数组
```

## 枚举

- 活动类型（ACTIVITY_TYPES）：gathering 聚会报名 / voting 投票 / chain 接龙。
- 活动状态（status）：preparing 筹备中 / open 报名中 / closed 已截止 / finished 已结束 / cancelled 已取消。
- 标签色：见 00-foundation 第六章（类型 gathering绿/voting橙/chain灰；状态 open绿/closed灰/finished无/其它红）。

# 三、接口

- 列表：`GET /v1/activities/`，参数 status、page、page_size。
- 详情：`GET /v1/activities/{id}/`。
- 发起：`POST /v1/activities/`。
- 报名：`POST /v1/activities/{id}/signup/`，`{ participant_count, bring_guests, note }`。
- 取消报名：`DELETE /v1/activities/{id}/signup/`。
- 投票：`POST /v1/activities/{id}/vote/`，`{ option_ids: number[] }`。
- 填接龙：`POST /v1/activities/{id}/chain/`，`{ will_attend, participant_count, note }`。
- 更新状态（发起人/有权限者）：`POST /v1/activities/{id}/update-status/`，`{ status }`。

> 删除活动不在普通端，仅管理后台（见 10-admin.md）；发起人不能删除活动（白皮书规则）。

# 四、活动列表页（对齐 ActivityListPage）

- 头部：标题"班级活动" + "发起活动"按钮。
- 状态筛选：单选按钮组 全部(空) / 报名中(open) / 已截止(closed) / 已结束(finished)。切换即重新加载。
- 列表卡片（点击进 /activities/{id}）：
  - 头部：类型标签 + 状态标签 + 标题。
  - 元信息行：发起人；地点（有则显示）；时间（start_time 有则显示）；聚会类型额外显示"N 人已报名"(signup_count)。
- 空状态"暂无活动"。分页 page_size=20。

# 五、发起活动页（对齐 ActivityCreatePage，含关键字段清洗）

公共字段：活动类型（单选，默认 gathering）、标题（必填）、说明（必填）、联系人信息（contact_info，选填）。

## 按类型显示的字段

- gathering（聚会报名）：
  - 地点（location）
  - 开始时间（start_time，datetime 选择）—— **必填校验**（缺失提示"请先选择开始时间"）
  - 人数上限（max_participants，数字 ≥1）
  - 报名截止时间（deadline，datetime）—— 在未选开始时间前禁用；**必须晚于开始时间**（否则提示"截止时间必须晚于开始时间"；缺失提示"请选择报名截止时间"）。当开始时间变化导致截止时间不再晚于开始时间时，自动清空截止时间。
  - 注意：**发起聚会不设置"是否可带家属"**（allow_guests 由报名人在报名时自行选择）。
- voting（投票）：
  - 允许多选（is_multi_choice，开关，默认 false）
  - 展示投票参与人（show_voter_names，开关，默认 false）
  - 允许修改投票（allow_vote_change，开关，默认 true）
  - 截止时间（deadline，选填）
  - 投票选项（vote_options）：可增删的文本输入列表，初始 2 项，至少保留 2 项（删除按钮在选项数 > 2 时出现）。
- chain（接龙）：
  - 截止时间（deadline，选填）

## 提交清洗逻辑（务必复刻，保证与后端契约一致）

构造 payload 时：

- voting：`vote_options = 选项文本过滤空白后的数组`；置 `start_time/max_participants/allow_guests` 为 undefined（不发）。
- chain：置 `start_time/max_participants/allow_guests/is_multi_choice/show_voter_names/allow_vote_change` 为 undefined。
- gathering：若有 start_time 转 `new Date(start_time).toISOString()`。
- 任意类型：若有 deadline 转 ISO。

成功提示"活动已发布"跳 /activities；失败"发布失败"。

> 在移动端用原生 DateTime 选择器替代 Web 的 `datetime-local` input，但保留"截止晚于开始、聚会开始时间必填"的校验语义，提交统一转 ISO8601。

# 六、活动详情页（对齐 ActivityDetailPage）

加载 `GET /activities/{id}`（骨架屏）。头部：类型标签 + 状态标签 + 标题 + "发起人：X · 时间" + 举报按钮(target_type=activity)。正文 description（保留换行）。

## 聚会（gathering）

- 信息区：地点、时间(start_time)、截止(deadline)、人数上限(max_participants，空显示"不限")。移动端用卡片式信息项（避免宽表格）。
- 报名名单（signups，标题"报名名单 (N)"）：每条 姓名(real_name) + 人数(participant_count) + 带家属(bring_guests ? 是:否) + 备注。移动端用卡片列表；空显示"暂无报名"。
- status==open 时显示"我要报名"，弹窗：
  - 提示（info）："报名使用你的真实姓名，是否带家属由报名人自行选择。"
  - 字段：参加人数(participant_count, ≥1)、带家属(bring_guests, 开关)、备注(note)。
  - 提交 `POST /activities/{id}/signup/`，成功"报名成功"刷新；失败"报名失败"。
- （取消报名接口存在 `DELETE /activities/{id}/signup/`，Web 详情页未显式放置按钮；移动端如需提供"取消我的报名"入口可调用该接口，行为以后端为准。）

## 投票（voting）

- status==open 时：选项用复选组，单选/多选由 is_multi_choice 控制（单选 max=1）。选完点"提交投票"，空选提示"请选择选项"。提交 `POST /activities/{id}/vote/` `{ option_ids }`，成功"投票成功"刷新；失败"投票失败"。
- 投票结果（vote_results）：每项"选项文本：N 票"；若该项带 voters（仅 show_voter_names 为真时后端返回）追加"（姓名、姓名…）"。

## 接龙（chain）

- 接龙列表（chain_records，标题"接龙列表"）：姓名 + 参加(will_attend ? 是:否) + 人数 + 备注。移动端卡片列表；空"暂无接龙"。
- status==open 时显示"填写接龙"，弹窗：
  - 提示（info）："接龙使用你的真实姓名，填写内容会展示在活动接龙列表中。"
  - 字段：是否参加(will_attend, 开关, 默认 true)、人数(participant_count, ≥1)、备注(note)。
  - 提交 `POST /activities/{id}/chain/`，成功"填写成功"刷新；失败"填写失败"。

## 通用

- "返回列表"按钮。
- 实名提示贯穿报名/投票/接龙弹窗。

# 七、订阅的实时事件

- 详情页：`activity.updated`（target_id==当前活动id → 重新加载）。
- 列表页：Web 未订阅实时事件（移动端可保持一致，靠下拉刷新）。

# 八、本模块红线

- 活动参与一律实名（报名/投票/接龙/发起）；不提供匿名。
- 发起人不能删除活动；删除仅管理后台、超级管理员。
- 聚会"是否带家属"由报名人决定，不由发起人设置。
- 聚会开始时间必填、截止时间须晚于开始时间。
- 提交时按类型清洗无关字段，时间转 ISO。
