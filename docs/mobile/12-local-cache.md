文章标题：移动端本地数据缓存技术方案（KV + Drift 结构化缓存）

# 一、背景与目标

当前移动端是纯在线架构：所有业务数据每次都实时打后端 REST 接口，本地只存登录 token（flutter_secure_storage）、实时 cursor（shared_preferences）和图片缓存（cached_network_image）。没有任何结构化业务数据落盘。

由此带来两个体验问题：

- 冷启动 / 切页时每个列表都要等一次网络往返，首屏空白。
- 断网时所有业务页面都拉不到数据，只能显示「网络连接异常 + 重试」错误态，看不到任何历史内容。

本方案引入两层本地缓存，两层物理上完全独立：

- KV 缓存：键值对类型的简单值（未读数、各列表的轻量元信息、最近一次同步时间戳等），用 SharedPreferences 存储（复用工程现有 `shared_preferences` 依赖与 `PrefsStorage` 封装），不引入额外存储引擎。仅存非敏感简单值。
- Drift 结构化缓存：列表 / 详情等结构化业务数据，落本地 SQLite，由 Drift 管理 schema、迁移与查询。含 PII 的实体走加密列。

读取策略统一采用 stale-while-revalidate（SWR）：先读缓存立即渲染，后台并行拉网络，成功后用新数据静默覆盖缓存并刷新 UI；网络失败则保留缓存内容（断网仍可见历史），仅在「无缓存且网络失败」时才回退到错误态。

# 二、需求边界（已与产品确认）

本节是实现红线，编码必须严格遵守。

第一，缓存范围：缓存全部业务数据——动态(posts)、活动(activities)、相册与照片(albums/photos)、生日(birthdays)、公告(announcements)、通讯录与个人资料(profile/classmates)、系统通知(notifications)。明确不缓存 admin 管理后台数据（admin 区始终走纯在线）、举报提交结果。

第二，敏感字段加密：通讯录详情 / 个人资料里的联系方式字段（手机号 phone、微信号 wechat、邮箱 email，以及它们各自的可见范围 phone_visibility / wechat_visibility / email_visibility）属于 PII，绝不明文落盘。落盘前用本地对称密钥做 AES-GCM 加密，读取时解密。密钥随机生成后存入 flutter_secure_storage（与 token 同级保护），不写日志、不进 Drift。

第三，用户隔离：所有缓存按当前登录用户的 account_id（UUID）隔离。Drift 每条记录带 owner_account_id 列；SharedPreferences 的 KV key 拼用户前缀（`tavern_kv_<accountId>_<businessKey>`）。读写都带上当前用户条件，杜绝「A 退出、B 登录看到 A 的数据」越权。退出登录时清空当前用户的全部缓存（按前缀清 KV + 删 Drift 该用户行；加密密钥保留，与用户无关）。

第三点补充——KV 不存敏感数据：SharedPreferences 在 Android 上是明文 XML，绝不写入任何联系方式 / PII，KV 只放非敏感简单值（未读数、各列表最近同步时间戳、轻量标记）。所有敏感字段一律走 Drift 加密列。

第四，权限一致性：缓存的内容是后端按当时权限返回的快照。客户端只做展示，不基于缓存做任何权限判断；权限以每次在线刷新后的后端响应为准。SWR 拉网络成功后必须用新响应整体覆盖旧缓存，避免展示过期的越权内容。

# 二点五、关键设计决策

- KV 与结构化物理分离：KV 用 SharedPreferences（复用现有 `shared_preferences` 依赖和 `lib/core/storage/prefs_storage.dart` 封装，扩展出带用户前缀的通用 KV API），结构化数据用 Drift SQLite。两套存储互不依赖，正好对应「key-value 类型单独缓存、结构化用 Drift」的诉求。KV 不引新依赖、不建表、不走加密链路，最轻量；代价是 KV 与 Drift 的用户隔离 / 登出清理需各自实现一遍（KV 按 key 前缀、Drift 按 owner 列），由统一的 `cacheStore.clearUser(accountId)` 串起来。
- 不为每个 feature 建强类型宽表：列表 / 详情条目数量多、字段差异大，逐表建模维护成本高。采用「通用文档表 + JSON payload」策略：每类缓存存为一行，payload 是该 feature 已有 Freezed 模型 `toJson()` 后的 JSON 字符串，读出时 `fromJson()` 还原。Drift 表只承载索引列（owner、cache_key、entity_type、entity_id、updated_at、payload、payload_enc）。既拿到 Drift 的事务 / 迁移 / 查询能力，又复用现有模型，零重复建模。
- 敏感字段单独加密列：含 PII 的实体（profile / classmate detail），payload 中剥离敏感字段后明文存 `payload`，敏感字段单独 JSON 化加密存 `payload_enc`。读出时解密 `payload_enc` 合并回 `payload` 再 `fromJson`。非 PII 实体 `payload_enc` 为空。

# 三、技术选型与依赖

新增依赖（pubspec.yaml）：

- drift: ^2.x —— SQLite ORM，提供表定义、迁移、类型安全查询。
- drift_flutter: ^0.x（或 sqlite3_flutter_libs + path_provider + path）—— 提供随平台打包的 sqlite3 动态库与数据库文件路径。
- cryptography: ^2.x —— 提供 AES-GCM 实现（也可用 encrypt 包；优先 cryptography，纯 Dart、API 简洁、支持 AES-GCM-256）。

dev 依赖：

- drift_dev: ^2.x —— 配合 build_runner 生成 Drift 代码。

build_runner 已在工程中（freezed/json_serializable/riverpod_generator），drift_dev 复用同一套生成流程：`dart run build_runner build --delete-conflicting-outputs`。

注：项目已有 build 代理与阿里云镜像配置（android/gradle.properties + settings.gradle.kts），新增 sqlite3 native 库不影响该链路，但首次构建会重新下载，需保持代理可用。

# 四、目录结构与分层

遵循项目现有「core 放全局基础、feature 分层」约定。缓存基础设施放 core，各 feature 的缓存读写胶水放各自 data 层。

```
lib/core/cache/
  app_database.dart          # Drift 数据库定义（表 + DAO + 迁移）
  app_database.g.dart        # 生成产物
  cache_tables.dart          # 表定义：CacheEntries（仅结构化数据，无 KV 表）
  crypto/
    cache_cipher.dart        # AES-GCM 加解密 + 密钥管理（flutter_secure_storage）
  cache_store.dart           # 高层封装：实体读写（含加密、用户隔离、LRU）+ 串联 KV 清理
  cache_providers.dart       # Riverpod providers（database / cacheStore）
  cached_resource.dart       # SWR 通用读取器：读缓存→发缓存→拉网络→覆盖→发新值
lib/core/storage/
  prefs_storage.dart         # 现有文件：扩展带用户前缀的通用 KV API（KV 缓存落点）
```

KV 缓存不新建文件，直接扩展现有 `lib/core/storage/prefs_storage.dart`：加一组 `kvGet/kvSet/kvRemove(accountId, key)` 方法（内部拼前缀 `tavern_kv_<accountId>_`）和 `clearUserKv(accountId)`（遍历 SharedPreferences keys 删该前缀）。

各 feature 的接入（以 posts 为例）：

- data 层：repository 不直接改签名；新增 feature 级缓存 key 常量与 entityType 常量（如在 posts_repository.dart 或单独 posts_cache_keys.dart）。
- application 层：新增 `cachedPostsProvider` 之类的 provider，内部用 `CachedResource` 把「读缓存」与「repository.fetchPosts」编排为 SWR 流。
- presentation 层：列表页改为消费 SWR provider（见第七节 UI 接入）。

# 五、数据库设计（Drift）

单数据库文件 `tavern_cache.db`，仅一张通用表（KV 不在 Drift 内，走 SharedPreferences）。

`cache_entries`（结构化数据，通用文档表）：

| 列 | 类型 | 说明 |
| --- | --- | --- |
| owner_account_id | TEXT | 所属用户 UUID（隔离键） |
| entity_type | TEXT | 实体类型（如 `post_list` / `post_detail` / `classmate_detail`） |
| cache_key | TEXT | 同类型下的唯一键（如列表的 `category=all&page=1`，详情的实体 id） |
| entity_id | TEXT | 可选，便于按 id 定位 / 失效（详情类填实体 id） |
| payload | TEXT | 非敏感字段 JSON（明文） |
| payload_enc | TEXT | 敏感字段 JSON 的 AES-GCM 密文（base64，含 nonce），无则空 |
| updated_at | INTEGER | 写入时间戳（ms），用于 SWR 新鲜度与 LRU 清理 |

主键：(owner_account_id, entity_type, cache_key)。
索引：(owner_account_id, entity_type) 便于整类失效与列表查询。

迁移：schemaVersion 从 1 起。后续加字段 / 表用 Drift 的 `MigrationStrategy`。由于 payload 是 JSON，业务模型字段增删不需要改表结构，仅在 Freezed 模型层处理向后兼容（缺字段用 `@Default`），大幅降低迁移频率。

# 六、加密设计（敏感字段）

- 算法：AES-GCM-256（cryptography 包 `AesGcm.with256bits()`）。GCM 自带完整性校验，篡改即解密失败。
- 密钥：首次使用时生成 32 字节随机密钥，base64 存入 flutter_secure_storage（key 如 `tavern_cache_aes_key`）。设备级、与用户无关、常驻。
- nonce：每次加密随机生成 12 字节，与密文、mac 一起编码进 `payload_enc`（格式 `base64(nonce)|base64(cipher)|base64(mac)` 或统一 JSON 包）。
- 加密范围：仅 profile / classmate detail 的 phone、wechat、email、phone_visibility、wechat_visibility、email_visibility、contact_visible_to 等联系方式相关字段。其余字段明文进 payload。
- 解密失败兜底：若密钥丢失 / 密文损坏导致解密失败，视为该实体缓存不可用（当作无缓存），不阻断流程，直接走网络拉取并重写缓存。

# 七、读取策略（SWR）与 UI 接入

`CachedResource<T>` 提供统一编排（伪代码）：

```
Stream<CacheState<T>> watch({
  required String entityType,
  required String cacheKey,
  required Future<T> Function() fetch,       // repository 网络请求
  required Map<String,dynamic> Function(T) toJson,
  required T Function(Map<String,dynamic>) fromJson,
  bool sensitive = false,
}) async* {
  // 1. 读缓存，命中则先 yield (data: cached, source: cache, loading: true)
  // 2. await fetch() 拉网络
  //    成功：写缓存（含加密）→ yield (data: fresh, source: network, loading: false)
  //    失败：若有缓存 → yield (data: cached, source: cache, loading: false, error: 断网提示「展示的是缓存」)
  //          若无缓存 → yield (error: asApiException(e).message, loading: false)
}
```

UI 接入策略（控制侵入度）：现有列表页是 ConsumerStatefulWidget 自持 `_posts` + try/catch。为降低改动风险与回归面，采用「最小侵入」接法，分两阶段：

- 阶段一（核心 4 tab + 公告/通知）：动态、活动、相册、生日、公告、通知列表页。在各页 `_loadFirst()` 内：先 `await cacheStore.readEntity(...)`，命中则立即 `setState` 渲染缓存（保留现有 `_posts` 结构，不重写为 Stream，最大限度复用现有分页 / 实时刷新逻辑）；随后照常 `fetchXxx()`，成功后覆盖列表并 `writeEntity(...)`；失败时——有缓存则保留并提示「当前为缓存内容」（轻量 SnackBar 或顶部条），无缓存才落 `_error` 错误态。`_loadMore()` 分页页暂不缓存（只缓存第 1 页作为离线兜底），避免缓存膨胀。
- 阶段二（详情 / 通讯录 / 个人资料）：详情页与含 PII 的页面同法接入，PII 走加密路径。

KV 缓存接入（SharedPreferences）：未读通知数写 KV，key 为 `notifications.unread_count`（实际落盘 `tavern_kv_<accountId>_notifications.unread_count`）。启动时先读 KV 显示角标，再拉 `/v1/notifications/unread-count/` 更新并回写 KV，断网保留上次值。KV 只存这类非敏感简单值。

# 八、生命周期与清理

- 初始化：Drift database 在 main() 中异步创建并 override `databaseProvider`，与现有 `prefsStorageProvider` override 并列（PrefsStorage 已在 main 初始化，KV API 是其方法扩展，无需新 provider）。
- 用户隔离写入：Drift 写操作的 owner_account_id、KV 的 key 前缀均取自 `authProvider.currentUser.accountId`；未登录 / 无 account_id 时不写缓存（仅在线）。
- 登出清理：在 `AuthNotifier.clearAuth()` 中调用 `cacheStore.clearUser(accountId)`，内部同时删 Drift `cache_entries` 该用户行 + 调 `prefsStorage.clearUserKv(accountId)` 清该用户 KV 前缀。AES 密钥保留（设备级）。
- 容量控制：cache_entries 按 (owner, entity_type) 做 LRU——每类保留最近 N 条（如详情类各 200 条），写入时顺带清理超量旧行（按 updated_at 升序删）。列表类按 cache_key 覆盖，天然不膨胀。
- 新鲜度：SWR 每次都拉网络刷新，不设过期时间（TTL）；缓存仅作「网络回来前的占位」与「断网兜底」。

# 九、验证计划

- 代码生成：`dart run build_runner build --delete-conflicting-outputs` 生成 drift / freezed 产物无冲突。
- 静态分析：`flutter analyze` 0 error / 0 warning。
- 构建：`flutter build apk --debug` 通过（exit 0 + 产出 app-debug.apk），确认 sqlite3 native 库随包打入。
- 功能自测（用户在 PyCharm/IDE 真机或模拟器，hot restart）：
  - 在线浏览动态 → 杀进程重启 → 断网启动：动态列表能展示上次缓存内容，顶部提示「缓存」。
  - 切到通讯录详情（断网）：非敏感字段显示，联系方式能正确解密显示（在线时缓存过的）。
  - A 登录浏览 → 退出 → B 登录：B 看不到 A 的任何缓存内容（验证隔离 + 登出清理）。
  - 在线时 SWR：先闪现缓存、随后被网络新值静默替换，无明显跳变。
- 安全自测：用 `adb` 拉出 `tavern_cache.db`，确认 cache_entries.payload 不含手机号 / 微信 / 邮箱明文，payload_enc 为密文。

# 十、实施步骤（落地顺序）

1. 加依赖（drift / drift_flutter / cryptography / drift_dev），pub get。
2. 写 cache_tables.dart + app_database.dart（单表 cache_entries + DAO + schemaVersion 1），跑 build_runner 生成。
3. 扩展 prefs_storage.dart：加带用户前缀的 KV API（kvGet/kvSet/kvRemove/clearUserKv）。
4. 写 cache_cipher.dart（密钥管理 + AES-GCM 加解密）。
5. 写 cache_store.dart（实体读写，含加密 / 用户隔离 / LRU；clearUser 同时清 Drift + KV）与 cache_providers.dart。
6. main() 初始化 database 并 override；AuthNotifier.clearAuth() 接登出清理。
7. 写 cached_resource.dart（SWR 编排，先供阶段一使用的同步读 + 异步刷新辅助方法）。
8. 阶段一接入：动态 / 活动 / 相册 / 生日 / 公告列表页 + 通知未读数 KV。
9. 阶段二接入：详情页 + 通讯录 / 个人资料（PII 加密路径）。
10. 全套验证（build_runner / analyze / build apk / 功能 / 安全自测）。
11. 中文 commit 提交。

# 十一、风险与回滚

- 风险：sqlite3 native 库使包体增大、首次构建变慢；缓解：drift_flutter 已是成熟方案，构建走现有代理。
- 风险：JSON payload 策略下，若 Freezed 模型字段语义变更（非新增），旧缓存反序列化可能错位；缓解：模型新增字段必带 `@Default`，破坏性变更时 bump schemaVersion 并在迁移中清空对应 entity_type。
- 风险：加密密钥若被系统清除（极端情况），历史 PII 缓存不可解；缓解：解密失败按无缓存处理，自动走网络重建，不崩溃。
- 回滚：缓存层是增量旁路，列表页保留原「直接 fetch」路径。若需回滚，移除 SWR 调用、保留 repository 原调用即可恢复纯在线行为，不影响接口契约。

# 十二、应用配置与偏好管理（SharedPreferences 统一规范）

本次顺带规范应用配置 / 偏好类数据，与缓存 KV 同样落 SharedPreferences，但与「缓存」用途区分清楚。统一原则：凡是「运行期可变、需跨启动保留、且非敏感」的轻量值，都收口到 `lib/core/storage/prefs_storage.dart`，不再散落各处或临时存。

## 12.1 三类数据的归属（重要边界）

| 类别 | 存哪里 | 例子 | 是否进 SharedPreferences |
| --- | --- | --- | --- |
| 编译期常量 / 部署配置 | `AppConfig`（dart-define） | apiBaseUrl、splashTitle、超时、分页大小、轮询间隔 | 否（不可运行期改） |
| 应用配置 / 用户偏好（运行期可变） | SharedPreferences（PrefsStorage） | 主题模式、是否启用 SSE、列表筛选记忆、上次选中 tab、是否已读引导 | 是（config 命名空间） |
| 缓存类简单 KV | SharedPreferences（PrefsStorage，带用户前缀） | 未读数、各列表最近同步时间戳 | 是（kv 命名空间，按 accountId 隔离） |
| 结构化业务数据 | Drift | 列表 / 详情 | 否（走 Drift） |
| 敏感 / 凭证 | flutter_secure_storage | token、缓存 AES 密钥 | 否（绝不进 prefs） |

红线重申：SharedPreferences 是明文存储，配置与缓存 KV 都只放非敏感值；任何 token / 密码 / 联系方式 / PII 一律走 secure_storage 或 Drift 加密列。

## 12.2 PrefsStorage 的职责重定位与命名空间

`PrefsStorage` 从「仅存实时 cursor」升级为应用统一的轻量持久化层，内部用 key 前缀划三个命名空间，互不冲突：

- 系统/内部状态：`tavern_realtime_last_event_id` 等（现有，保持不变）。
- 应用配置 / 偏好（全局，不分用户）：前缀 `tavern_cfg_`，如 `tavern_cfg_theme_mode`、`tavern_cfg_enable_sse`。提供强类型读写方法（如 `ThemeMode get themeMode` / `setThemeMode(...)`），不暴露裸 key 给业务层。
- 缓存 KV（按用户隔离）：前缀 `tavern_kv_<accountId>_`，通用 `kvGet/kvSet/kvRemove(accountId, key)` + `clearUserKv(accountId)`（见第四节）。

配置类是否按用户隔离：默认全局（主题 / SSE 开关等是设备偏好，与账号无关，登出不清）。若未来出现「按账号记忆的偏好」（如某用户的列表默认筛选），再用 `tavern_cfg_<accountId>_` 子前缀并纳入 `clearUser` 清理；当前无此需求，保持全局。

## 12.3 现状与本次落地范围

工程现状：运行期持久化仅有实时 cursor 一项；主题 / 语言 / SSE 开关等目前是编译期 dart-define 或内存态，无运行期可变偏好被持久化。因此本节落地以「建立规范 + 预留接口」为主，不强行迁移不存在的状态：

- 必做：扩展 PrefsStorage 支持 `tavern_cfg_` 命名空间的强类型读写脚手架（含至少一个示例项，如 themeMode，默认 system），并补齐缓存 KV API。
- 暂不做（无现存需求，避免过度设计）：把 SSE 开关从 dart-define 改成运行期可切换、主题切换 UI 等——这些属于功能需求，等真有需求时基于此规范补。
- 配置项的初始化：PrefsStorage 已在 main() 创建并 override，配置读取是同步的（SharedPreferences 已加载），App 启动即可读到主题等偏好用于首帧渲染。

## 12.4 验证补充

- 配置读写：设置 themeMode → 杀进程重启 → 仍是上次设置值（验证持久化）。
- 命名空间隔离：登出清理只动 `tavern_kv_<accountId>_` 前缀，`tavern_cfg_` 与 `tavern_realtime_` 不受影响（配置和系统状态跨账号保留）。

# 十三、离线登录态（让缓存真正可达）

## 13.1 问题

前面的内容缓存只有在「进得了内容页」的前提下才有意义。但原启动鉴权流程是纯在线的：`bootstrap()` 在持有 token 时无条件调 `/auth/me/`，离线时该请求抛网络错误，旧逻辑的兜底是「失败即 `clearAuth()`」——结果离线启动等于被强制登出、踢回登录页，前面做的所有内容缓存都看不到。

根因有两点：一是没有缓存「当前用户是谁」的信息，离线无从恢复登录态；二是 `loadCurrentUser` 没区分「网络断了」和「认证真失效（token 过期/被封）」，把断网也当成登出信号。

## 13.2 方案

登录态由「token + 当前用户快照」两部分构成，分别落在合适的存储：

- token（access/refresh）：继续留 `flutter_secure_storage`，不变。
- 当前用户快照（CurrentUser JSON，含 email 等 PII）：同样写 `flutter_secure_storage`（key `tavern_current_user`）。不进 SharedPreferences（明文红线），也不进 Drift 加密层——因为启动早期账号上下文尚未建立、Drift 缓存按 accountId 隔离反而不便，而「我是谁」本就属于凭证范畴，与 token 同层最自然。

启动与刷新流程改为离线友好：

1. `bootstrap()`：有 token 时先 `_restoreCachedUser()` 用本地快照立即恢复登录态（离线也能马上拿到账号状态进内容页），再后台 `loadCurrentUser()` 在线刷新。
2. `loadCurrentUser()` 成功：刷新状态并 `_persistUser()` 回写最新快照。
3. `loadCurrentUser()` 失败，区分错误类型（用项目既有 `asApiException(e).isNetworkError` 判断，即 `statusCode==null` 的断网/超时）：
   - 网络错误且仍持有 token：保留 token 与缓存快照，仅标记 `userLoaded=true` 放行，不登出；
   - 真正认证失效（401 刷新失败时 dio 拦截器已清 token；或非网络类错误且无 token）：`clearAuth()`。
4. `clearAuth()` / `TokenStorage.clear()`：一并清除用户快照，避免残留。

## 13.3 账号状态的取舍（方案 A）

离线时账号的审核/封禁状态用的是「上次在线」的缓存快照。若用户在服务端被改为 banned/restricted，离线启动仍会用旧的 normal 状态放行进 home；等恢复网络后台 `me()` 刷新会拿到新状态并由路由守卫自动纠正（踢回审核页）。这是离线缓存的固有取舍，取「体验优先」：离线最多看到自己上次缓存的内容，联网即失效，风险可接受。

## 13.4 安全边界

- 用户快照含 PII，必须走 secure_storage，绝不写明文 prefs；登出/失效随 token 一起清除。
- 断网不再触发登出，但 401（token 真失效）仍会清空登录态——靠 `isNetworkError`（`statusCode==null`）与 401（`statusCode!=null`）天然区分，互不误伤。

## 13.5 验证

- 登录成功后杀进程、开飞行模式重启 → 不进登录页，直接进 home，列表/详情显示上次缓存内容。
- 在线登出 → 重启仍要求登录（快照已清）。
- token 真过期（在线 401 刷新失败）→ 正常踢回登录页（不被误判为网络错误）。
