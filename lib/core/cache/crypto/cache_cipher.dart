import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 敏感字段加密器（AES-GCM-256）。
///
/// 用途：对缓存中的 PII（手机号 / 微信 / 邮箱及可见范围）加密后存入 Drift 的
/// payload_enc 列，读取时解密。GCM 自带完整性校验，篡改即解密失败。
///
/// 密钥：首次使用时生成 32 字节随机密钥，base64 存入 flutter_secure_storage
/// （与 token 同级保护）。设备级、与用户无关、常驻。绝不写日志、不进 Drift。
class CacheCipher {
  CacheCipher({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions:
                  IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  final FlutterSecureStorage _storage;
  final AesGcm _algorithm = AesGcm.with256bits();

  static const _keyStorageKey = 'tavern_cache_aes_key';

  SecretKey? _cachedKey;

  /// 取得（或首次生成并持久化）对称密钥。
  Future<SecretKey> _secretKey() async {
    if (_cachedKey != null) return _cachedKey!;
    final existing = await _storage.read(key: _keyStorageKey);
    if (existing != null && existing.isNotEmpty) {
      final bytes = base64Decode(existing);
      _cachedKey = SecretKey(bytes);
      return _cachedKey!;
    }
    final fresh = await _algorithm.newSecretKey();
    final freshBytes = await fresh.extractBytes();
    await _storage.write(
      key: _keyStorageKey,
      value: base64Encode(freshBytes),
    );
    _cachedKey = fresh;
    return fresh;
  }

  /// 加密明文，返回自包含的 base64 字符串：`base64(nonce).base64(cipher).base64(mac)`。
  Future<String> encryptString(String plainText) async {
    final key = await _secretKey();
    final nonce = _algorithm.newNonce();
    final secretBox = await _algorithm.encrypt(
      utf8.encode(plainText),
      secretKey: key,
      nonce: nonce,
    );
    return [
      base64Encode(secretBox.nonce),
      base64Encode(secretBox.cipherText),
      base64Encode(secretBox.mac.bytes),
    ].join('.');
  }

  /// 解密由 [encryptString] 产生的字符串。
  ///
  /// 解密失败（密钥丢失 / 密文损坏 / 篡改）抛 [CacheDecryptException]，
  /// 调用方应按「无缓存」处理并走网络重建，不应崩溃。
  Future<String> decryptString(String encoded) async {
    final parts = encoded.split('.');
    if (parts.length != 3) {
      throw const CacheDecryptException('密文格式非法');
    }
    try {
      final key = await _secretKey();
      final secretBox = SecretBox(
        base64Decode(parts[1]),
        nonce: base64Decode(parts[0]),
        mac: Mac(base64Decode(parts[2])),
      );
      final clear = await _algorithm.decrypt(secretBox, secretKey: key);
      return utf8.decode(clear);
    } on CacheDecryptException {
      rethrow;
    } catch (e) {
      throw CacheDecryptException('解密失败: $e');
    }
  }
}

/// 解密失败异常。调用方应将其视为缓存不可用（当作无缓存）。
class CacheDecryptException implements Exception {
  const CacheDecryptException(this.message);
  final String message;
  @override
  String toString() => 'CacheDecryptException: $message';
}
