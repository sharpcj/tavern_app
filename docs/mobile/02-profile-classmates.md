文章标题：移动端开发需求 · 02 个人资料与同学通讯录

> 模块：个人资料维护、同学通讯录列表与详情。源码依据：`ProfileEditPage.vue`、`ClassmateListPage.vue`、`ClassmateDetailPage.vue`、`api/profile.ts`。通用约定见 `00-foundation.md`。

# 一、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 个人资料编辑 | /profile/edit | 需登录 + 审核通过 |
| 通讯录列表 | /classmates | 需登录 + 审核通过 |
| 同学详情 | /classmates/:accountId | 需登录 + 审核通过 |

# 二、数据模型

## ProfileData（GET /v1/me/profile/）

```
real_name: string
nickname: string
email: string
avatar_url: string
avatar_visible: boolean          // 头像是否对其他同学公开
real_name_visible: boolean       // 真实姓名是否公开展示
city: string
occupation: string
bio: string
birthday_month: number | null    // 1-12 或 null
show_birthday: boolean
phone: string
phone_visibility: 'everyone' | 'selected' | 'only_me'
wechat: string
wechat_visibility: 'everyone' | 'selected' | 'only_me'
email_visibility: 'everyone' | 'selected' | 'only_me'
contact_visible_to: string[]     // 当某项可见性为 selected 时，指定可见的同学 account_id 列表
created_at: string
updated_at: string
```

## ClassmateListItem（GET /v1/classmates/）

```
account_id: string
real_name: string
nickname: string
avatar_url: string
city: string
occupation: string
bio: string
birthday_month: number | null
```

## ClassmateDetail（GET /v1/classmates/{account_id}/）

继承 ClassmateListItem，额外：

```
email: string | null    // null 表示对当前用户不可见
phone: string | null
wechat: string | null
```

# 三、接口

- 我的资料：`GET /v1/me/profile/`。
- 更新资料：`PATCH /v1/me/profile/`（含头像时用 multipart：字段 `avatar` 放 File，其余字段普通字段；数组字段 contact_visible_to 多次 append）。
- 通讯录列表：`GET /v1/classmates/`，参数 `search`、`city`、`occupation`、`page`、`page_size`（白名单，勿自造）。
- 同学详情：`GET /v1/classmates/{account_id}/`。

# 四、个人资料编辑页（对齐 ProfileEditPage）

页面说明："以下信息将展示在同学通讯录中。联系方式默认仅自己可见，你可以根据需要调整可见范围。"

进入时 `GET /me/profile/` 填充表单（加载用骨架屏）。

## 分区一：公开资料

- 真实姓名：**只读/禁用**，提示"真实姓名用于身份审核和活动实名，注册后不可修改。如需更正请联系管理员。"（不提交此字段）
- 昵称：可编辑，提示"发动态、评论时默认显示的名称，可随时修改。"
- 真实姓名公开展示（real_name_visible）：开关，提示"关闭后，生日祝福等偏公开展示位置优先显示昵称，不额外展示真实姓名。"（默认 false）
- 头像：
  - 展示当前头像（UserAvatar，size 72），选新图后本地预览。
  - 限制：JPG/PNG/GIF/WebP；文件 ≤ 512 KB；宽高 ≤ 1024 像素。
  - 校验失败提示："请选择 JPG、PNG、GIF 或 WebP 图片" / "头像图片不能超过 512 KB"。
- 头像公开展示（avatar_visible）：开关，提示"关闭后，其他同学在通讯录、同学详情、生日等页面会看到默认头像；你自己仍可在个人资料页看到已上传头像。"（默认 true）
- 当前城市（city）、职业或行业（occupation）：文本输入。
- 个人简介（bio）：多行文本。
- 生日月份（birthday_month）：下拉选择 1-12 月，可清空（选填）。**绝不提供年份/日期输入。**
- 生日板块展示（show_birthday）：开关，提示"开启后，你只会在对应月份出现在'本月生日同学'列表中，系统不会展示年份和具体日期。"（默认 false）

## 分区二：联系方式

提示条（info）："联系方式默认仅自己可见。选择「所有人可见」后，所有审核通过的同学都能看到。选择「指定同学可见」后，只有你选择的同学能看到。"

- 手机号（phone）输入 + 手机号可见范围（phone_visibility）单选：所有人可见(everyone) / 指定同学可见(selected) / 仅自己可见(only_me)。
- 微信号（wechat）输入 + 微信号可见范围（wechat_visibility）单选：同上。
- 邮箱可见范围（email_visibility）单选：同上。**注意：邮箱本身没有输入框（邮箱来自账号，不可改），只可设置可见范围。**
- 指定可见的同学（contact_visible_to）：当 phone_visibility / wechat_visibility / email_visibility **任意一项为 selected** 时显示。多选 + 远程搜索：输入关键词调 `GET /v1/classmates/?search=...&page_size=20`，选项 label 为 `真实姓名（昵称）`，value 为 account_id。

## 默认值（新建/未填时）

avatar_visible=true、real_name_visible=false、birthday_month=null、show_birthday=false、三个 visibility 均为 only_me、contact_visible_to=[]。

## 提交（PATCH /me/profile/）

只提交以下字段（**不提交 real_name、email、created_at、updated_at**）：nickname、city、occupation、bio、avatar_visible、real_name_visible、birthday_month、show_birthday、phone、phone_visibility、wechat、wechat_visibility、email_visibility、contact_visible_to、avatar（仅当选了新头像）。

成功后用返回值回填表单，清除本地预览，提示"资料已保存"；失败提示"保存失败，请重试"。保存成功应触发全局头像刷新（顶栏头像）。

# 五、通讯录列表页（对齐 ClassmateListPage）

- 搜索区：关键词（搜索姓名/城市/行业，回车或点搜索触发）、城市筛选、行业筛选、搜索按钮。清空某筛选时也重新加载。
- 列表（Web 用表格，移动端建议卡片列表）：头像（UserAvatar size 40）、姓名(real_name)、称呼(nickname，空显示 "-")、城市、职业/行业、生日月份（有则 "N 月"，无则 "-"）。
- 点击行进入 `/classmates/{account_id}`。
- 分页 page_size=20。

# 六、同学详情页（对齐 ClassmateDetailPage）

- 头部：头像（size 64）+ 姓名（real_name）+ 昵称（有则"（昵称）"）+ 一行"城市 · 职业"（空时"未填写城市/未填写职业"）。
- 基本信息（描述列表）：城市、职业/行业、生日月份（有则"N 月"，无则"未填写"）、个人简介（空则"暂无简介"）。
- 联系方式（描述列表）：邮箱、手机号、微信号。**字段为 null 时显示"未公开"**（后端已按对方可见范围 + contact_visible_to 决定是否返回真实值）。
- 返回通讯录按钮。
- 同学不存在时显示空状态"同学不存在"。

# 七、订阅的实时事件

本模块页面不订阅实时事件。

# 八、本模块红线

- 真实姓名不可在客户端修改（只读）。
- 生日仅月份，无年份/日期。
- 联系方式可见性完全由后端裁决；客户端见 null 即"未公开"，不得尝试推断或绕过。
- 头像/联系方式可见性开关语义须与上文提示一致，不得简化掉提示文案造成误解。
