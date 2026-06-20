文章标题：移动端开发需求 · 01 账号与身份审核

> 模块：注册、登录、审核状态、社区公约。源码依据：`RegisterPage.vue`、`LoginPage.vue`、`ReviewStatusPage.vue`、`CommunityConventionPage.vue`、`api/auth.ts`、`stores/auth.ts`。通用约定见 `00-foundation.md`。

# 一、模块定位

账号是所有内部模块的前置门控。注册需管理员审核；只有 review_status=approved 且 account_status=normal 的用户才能进入内部社区。未登录只能访问登录、注册、社区公约、开屏。

# 二、页面清单

| 页面 | 路由 | 守卫 |
| --- | --- | --- |
| 注册页 | /register | 仅游客 |
| 登录页 | /login | 仅游客 |
| 社区公约页 | /community-convention | 无需登录（注册前可访问） |
| 审核状态页 | /review-status | 需登录 |

# 三、数据模型

## CurrentUser（GET /v1/auth/me/）

```
id: number
account_id: string         // UUID，系统内稳定唯一标识，用于判断"是否本人作者"等
email: string
real_name: string
high_school: string
high_school_class: string
nickname: string
extra_info: string
role: string               // classmate / moderator / super_admin
role_display: string
review_status: string      // pending / approved / rejected / need_more_info
review_status_display: string
account_status: string     // normal / restricted / banned
account_status_display: string
review_message: string     // 审核留言/拒绝原因/补充说明
date_joined: string
```

## RegisterPayload（POST /v1/auth/register/）

```
email: string              // 必填，邮箱格式
password: string           // 必填，至少 8 位
password_confirm: string   // 必填，须与 password 一致
real_name: string          // 必填，真实姓名
high_school: string        // 必填，高三所在学校
high_school_class: string  // 必填，高三所在班级（如"高三一班"）
nickname?: string          // Web 表单将其设为必填校验
extra_info?: string        // 选填，班主任/座位/寝室/城市等辅助说明
```

## TokenPair（POST /v1/auth/token/ 与 refresh/）

```
access: string
refresh: string
```

# 四、注册页（对齐 RegisterPage）

## 表单字段与提示

- 邮箱、密码、确认密码、真实姓名、昵称、高三所在学校、高三所在班级、其它信息（选填）。
- 字段说明文案（原样保留）：
  - 真实姓名："用于身份审核和活动实名，不会默认公开。可在个人资料中设置是否展示。"
  - 昵称："发动态、评论时默认显示的名称。可随时在个人资料中修改。"
  - 班级 placeholder："例如：高三一班"
  - 其它信息 placeholder："可填写班主任、座位、寝室、毕业后所在城市等辅助说明"
- 信息提示条（info）："注册后需等待管理员审核，审核通过后才算正式注册成功。"

## 校验规则（对齐 Web rules）

- 邮箱：必填 + 邮箱格式。
- 密码：必填 + 至少 8 位。
- 确认密码：必填 + 须等于密码（不一致提示"两次输入的密码不一致"）。
- 真实姓名：必填。
- 昵称：必填。
- 高三所在学校：必填。
- 高三所在班级：必填。

## 社区公约勾选（强制门控）

- 必须有勾选项："我已阅读并同意《社区公约》，理解本网站仅面向同班同学开放，注册信息将用于身份审核和社区治理。"
- 《社区公约》是可点击链接，跳转 `/community-convention`。
- 未勾选时提交按钮禁用；点提交若未勾选提示"请先勾选同意社区公约"。
- 命名固定为"社区公约"，不要叫"用户协议"。

## 提交流程

- 调 `POST /v1/auth/register/`，成功提示"注册申请已提交，请等待管理员审核"，跳转登录页。
- 注册不直接登录（不返回 token）。
- 失败提示"注册失败，请检查填写信息"。

# 五、登录页（对齐 LoginPage）

- 字段：邮箱、密码（密码框可显隐）。
- 页面说明："登录后可查看账号审核状态。待审核用户暂不能访问内部社区内容。"
- 提交前校验邮箱和密码非空（缺失提示"请填写邮箱和密码"）。
- 调 `POST /v1/auth/token/` 拿 token → 保存 → `loadCurrentUser()`。
- 成功后跳转（对齐 00-foundation 第七章登录跳转）：
  - approved + normal：跳 `redirect` 查询参数页；若 redirect 为 /login 或 /register 则改去 /home；无 redirect 去 /home。
  - 否则跳 /review-status。
- 失败提示"登录失败，请检查邮箱和密码"。
- 提供"还没有账号，去注册"入口。

# 六、审核状态页（对齐 ReviewStatusPage）

进入时若未登录直接跳登录；否则调 `loadCurrentUser()` 刷新。

展示（描述列表）：

- 账号标识（account_id）、邮箱、真实姓名、高三所在学校、高三所在班级。
- 审核状态：用标签展示 review_status_display，标签色 approved→绿、rejected→红、need_more_info→橙、其它→灰。
- 审核说明：仅当 review_message 非空时展示。

状态提示条（info，按 review_status 文案）：

- approved："账号已审核通过，后续内部社区模块上线后即可访问。"（移动端可改为"账号已审核通过，可进入社区"）
- rejected："账号审核未通过，如需申诉请联系管理员。"
- need_more_info："管理员需要你补充资料，补充资料入口将在后续模块完善。"
- 默认（pending）："账号正在等待管理员审核，请耐心等待。"

操作：

- "刷新状态"按钮：重新 loadCurrentUser。
- "退出登录"：清空登录态并跳登录页。

补充资料：当前 Web 未提供独立补充资料表单（提示语写"将在后续模块完善"）。移动端第一版同样以提示为主；若后端提供了补充资料接口再接入，不要自造。

# 七、社区公约页（对齐 CommunityConventionPage）

静态内容页，注册前可访问。完整结构（十节，文案与 Web 完全一致，移动端原样呈现）：

1. 引言："Tavern 是面向高中同班同学的私密社区。注册和使用本网站，表示你理解并愿意遵守以下公约。"
2. 顶部提示条（info）："本社区只面向经审核确认的同班同学开放。未经审核通过，不能访问站内内容。"
3. 一、身份可信（真实姓名、不得冒用/借用/转让账号、真实姓名用途）
4. 二、访问受限（非公开论坛、未审核不能访问、勿外传）
5. 三、自愿分享与隐私优先（自愿、联系方式默认不公开、不得强迫他人公开）
6. 四、内容可管、责任可追溯（遵守规则、昵称展示但后台留真实账号、管理员可处理）
7. 五、活动必须实名（实名、责任自负、费用说明）
8. 六、不提供私信和小群（无私信/小群/群聊、外部联系自负）
9. 七、禁止事项（隐私泄露、攻击谣言违法诈骗广告、恶意举报干扰、诱导高风险群组）
10. 八、举报、处理与申诉
11. 九、免责声明与责任边界（平台性质、用户内容责任、活动责任、费用、第三方、服务变更）
12. 十、使用确认

页脚操作："返回注册"（去 /register）、"去登录"（去 /login）。

> 注：完整文案见 `frontend/src/pages/CommunityConventionPage.vue`，移动端应原样搬运，不得删改或自行改写公约内容（公约基于白皮书，属治理文本）。

# 八、订阅的实时事件

本模块页面不订阅实时事件。

# 九、本模块红线

- 注册必须勾选社区公约方可提交。
- 真实姓名、学校、班级为身份审核依据，必填。
- 不在客户端日志记录密码/token。
- 审核未通过用户登录后只能停在审核状态页，不得进入任何内部页面。
