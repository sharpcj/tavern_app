文章标题：移动端开发需求 · 09 举报

> 模块：举报（可复用组件 + 提交）。源码依据：`components/ReportButton.vue`、`api/reports.ts`。管理端举报处理见 `10-admin.md`。通用约定见 `00-foundation.md`。

# 一、定位

举报是一个复用组件，出现在动态、评论、照片、照片评论、活动、生日祝福的操作区。普通用户只负责"提交举报"；管理员在管理后台处理。

# 二、数据模型

## ReportPayload（POST /v1/reports/）

```
target_type: 'post' | 'comment' | 'photo' | 'photo_comment' | 'activity' | 'birthday_wish'
object_id: number
reason: string
description: string
```

## 举报理由（REPORT_REASONS，固定 8 项）

```
privacy     涉及隐私
false_info  内容不实
abuse       攻击辱骂
ad          广告推广
fraud       诈骗或诱导转账
illegal     违法违规
copyright   侵犯肖像权或著作权
other       其他原因
```

# 三、接口

- 提交举报：`POST /v1/reports/`，body 为 ReportPayload。

# 四、组件交互（对齐 ReportButton）

- 入口：文本小按钮"举报"（warning 色，size small）。
- 点击弹出对话框（移动端用底部弹窗或对话框，标题"举报内容"）：
  - 举报理由：下拉选择（REPORT_REASONS），默认 `other`。
  - 补充说明（description）：多行文本，placeholder"可选，说明具体情况"，选填。
  - 操作："取消" / "提交举报"。
- 提交：调 `POST /v1/reports/`，传 target_type、object_id、reason、description。成功提示"举报已提交，管理员会尽快处理"，关闭弹窗并重置表单（reason 回到 other、description 清空）。
- 组件参数：targetType（ReportTargetType）、objectId（number）。

# 五、各模块的 target_type 对照

| 被举报对象 | target_type | 出现位置 |
| --- | --- | --- |
| 动态 | post | 动态详情头部 |
| 评论/回复 | comment | 动态详情每条评论/回复 |
| 照片 | photo | 照片详情 |
| 照片评论/回复 | photo_comment | 照片详情每条评论/回复 |
| 活动 | activity | 活动详情头部 |
| 生日祝福 | birthday_wish | 生日祝福每条留言 |

# 六、本模块红线

- 举报理由用固定 8 项枚举值，不自造。
- 提交后给出统一成功提示，不暴露后端处理细节。
- 举报记录属敏感数据，普通用户不可查看他人举报或处理结果（仅管理后台可见）。
