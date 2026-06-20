文章标题：移动端开发需求 · 07 生日祝福

> 模块：本月生日同学 + 祝福留言 + 发布祝福。源码依据：`BirthdayPage.vue`、`api/birthdays.ts`。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 生日祝福 | /birthdays | 需登录 + 审核通过 |

单页内含三块：本月生日同学、送上祝福（表单）、祝福留言（列表）。

# 二、数据模型

## BirthdayClassmate（GET /v1/birthdays/current-month/）

```
account_id: string
real_name: string
nickname: string
display_name: string
avatar_url: string
city: string
birthday_month: number    // 仅月份
```

## BirthdayWish（GET /v1/birthdays/wishes/）

```
id: number
recipient_account_id: string | null
recipient_name: string
display_name: string
content: string
display_mode: string
created_at: string
```

# 三、接口

- 本月生日同学：`GET /v1/birthdays/current-month/`（只返回当前月份且开启 show_birthday 的同学）。
- 祝福列表：`GET /v1/birthdays/wishes/`，参数 recipient、page、page_size。
- 发布祝福：`POST /v1/birthdays/wishes/`，`{ recipient_account_ids?: string[], content, display_mode }`，返回创建的 BirthdayWish 数组（可一次祝福多人）。
- 删除祝福：`DELETE /v1/birthdays/wishes/{id}/`。

# 四、页面交互（对齐 BirthdayPage）

页面顶部说明："这里只展示本月生日同学和生日月份，不展示出生年份和具体日期。祝福内容公开在班级内部，不提供私信或小群祝福。"

## 本月生日同学

- 网格卡片：头像(UserAvatar size 48) + display_name + "N 月生日（· 城市）"。
- 卡片可点选作为祝福对象（选中态：边框 #409EFF、背景 #ECF5FF）。点选与下方"祝福对象"多选联动（toggleRecipient）。
- 空状态"本月暂无同学开启生日展示"。

## 送上祝福（表单）

- 祝福对象（selectedRecipientIds）：多选下拉（collapse-tags），选项为本月生日同学（label=display_name，value=account_id）；可不选。提示"不选择具体同学时，祝福会发布给'本月生日同学'，不会产生定向通知。"
- 快捷祝福语：下拉选择一条默认祝福语，选中后填入祝福内容（也可手动输入）。10 条默认祝福语（原样）：
  1. 愿你新的一岁平安顺遂，日子明亮又自在。
  2. 生日快乐，愿每一个小愿望都慢慢实现。
  3. 祝你一路有光，所遇皆暖，所行皆坦。
  4. 愿今天的快乐延续到往后的每一天。
  5. 新的一岁，愿你有热爱、有收获，也有好好休息的余地。
  6. 祝你生日快乐，生活有惊喜，心里有底气。
  7. 愿这一岁比上一岁更从容，也更接近想成为的自己。
  8. 祝福送到，愿你健康、开心、被生活温柔以待。
  9. 愿你新的一岁，眼里有星河，身边有良友。
  10. 生日快乐，愿岁月不负努力，也不缺温柔。
- 祝福内容（content，多行）：必填，空提示"请输入祝福内容"。
- 展示身份（display_mode）：单选 真实姓名/昵称，默认 real_name。
- "发布祝福"：提交 `POST /v1/birthdays/wishes/`（recipient_account_ids=已选、content、display_mode），成功"祝福已发布"，清空内容与快捷选择，刷新祝福列表。

## 祝福留言（列表）

- 每条：发布者(display_name) + "祝 {recipient_name}" + 时间 + 内容 + 举报按钮(ReportButton target_type=birthday_wish)。
- 空状态"暂无祝福留言"。Web 取 page_size=50。

# 五、订阅的实时事件

本页 Web 未订阅实时事件（移动端保持一致，靠进入加载/下拉刷新）。

# 六、本模块红线

- 只展示生日月份，绝不展示年份/具体日期。
- 只展示本月、且开启展示的同学（由后端保证）；不得通过其它方式提示未开启同学的生日。
- 不提供私信/小群祝福；祝福公开在板块内，可举报。
- display_mode 仅 real_name / nickname。
