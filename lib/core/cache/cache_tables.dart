import 'package:drift/drift.dart';

/// 结构化缓存通用文档表。
///
/// 不为每个 feature 建强类型宽表：列表 / 详情条目数量多、字段差异大。
/// 采用「通用文档表 + JSON payload」策略——每类缓存存为一行，
/// payload 是该 feature 已有 Freezed 模型 toJson() 后的 JSON 字符串。
///
/// 含 PII 的实体（profile / classmate detail）：非敏感字段明文存 [payload]，
/// 敏感字段（手机号 / 微信 / 邮箱及可见范围）单独 JSON 化并 AES-GCM 加密后存 [payloadEnc]。
///
/// 所有行按 [ownerAccountId] 隔离，杜绝跨用户越权。
class CacheEntries extends Table {
  /// 所属用户 UUID（隔离键）。
  TextColumn get ownerAccountId => text()();

  /// 实体类型，如 `post_list` / `post_detail` / `classmate_detail`。
  TextColumn get entityType => text()();

  /// 同类型下的唯一键，如列表的 `category=all&page=1`、详情的实体 id。
  TextColumn get cacheKey => text()();

  /// 可选：实体 id，便于按 id 定位 / 失效（详情类填实体 id）。
  TextColumn get entityId => text().nullable()();

  /// 非敏感字段 JSON（明文）。
  TextColumn get payload => text()();

  /// 敏感字段 JSON 的 AES-GCM 密文（base64 编码，含 nonce + mac），无则为空串。
  TextColumn get payloadEnc => text().withDefault(const Constant(''))();

  /// 写入时间戳（ms），用于 LRU 清理与新鲜度判断。
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {ownerAccountId, entityType, cacheKey};
}
