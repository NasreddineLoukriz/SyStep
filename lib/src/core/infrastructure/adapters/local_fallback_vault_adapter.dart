import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:hive/hive.dart';
import 'package:sycore_client/sycore_client.dart' as sycore;

import '../../domain/exceptions/sysstep_exception.dart';
import '../../domain/ports/encrypted_storage_port.dart';

/// AES-256-GCM local vault used while a SyCore server is unavailable.
///
/// Records use a versioned JSON envelope containing a fresh 96-bit nonce and
/// AES-GCM ciphertext+tag. Associated data binds a record to its Hive key, so
/// moving one ciphertext to another key fails authentication.
///
/// The master key is device-local. On platforms without an OS keystore this is
/// still weaker than a hardware-backed vault, but the record data is genuine
/// authenticated AES-256-GCM rather than Base64 encoding.
class LocalFallbackVaultAdapter implements EncryptedStoragePort {
  Box<dynamic>? _box;
  Uint8List? _masterKey;
  String? _legacyMasterKeyText;

  static const _boxName = 'local_vault';
  static const _masterKeyStorageKey = '__master_key__';
  static const _formatStorageKey = '__format__';
  static const _formatVersion = 'aes-256-gcm-v1';

  LocalFallbackVaultAdapter();

  Future<Box<dynamic>> _openBox() async {
    final existing = _box;
    if (existing != null) return existing;
    final box = Hive.isBoxOpen(_boxName)
        ? Hive.box<dynamic>(_boxName)
        : await Hive.openBox<dynamic>(_boxName);
    _box = box;
    _legacyMasterKeyText = box.get(_masterKeyStorageKey) as String?;
    return box;
  }

  @override
  Future<void> initialize({Map<String, dynamic>? options}) async {
    try {
      await _openBox();
      await _getMasterKeyOrCreate();
    } catch (e) {
      throw VaultException('Failed to initialize LocalFallbackVaultAdapter: $e');
    }
  }

  @override
  Future<void> storeEncrypted(String key, dynamic data) async {
    try {
      final box = await _openBox();
      final masterKey = await _getMasterKeyOrCreate();
      final nonce = sycore.randomBytes(12);
      final plain = Uint8List.fromList(utf8.encode(jsonEncode(data)));
      final sealed = await sycore.aeadSeal(
        key: masterKey,
        plain: plain,
        nonce: nonce,
        aad: _aadFor(key),
      );
      final envelope = jsonEncode({
        'v': 1,
        'alg': 'AES-256-GCM',
        'nonce': sycore.b64u(nonce),
        'sealed': sycore.b64u(sealed),
      });
      await box.put(key, envelope);
      await box.put(_formatStorageKey, _formatVersion);
    } catch (e) {
      throw VaultException('Failed to store encrypted data for key "$key": $e');
    }
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    try {
      final box = await _openBox();
      final stored = box.get(key);
      if (stored == null) return null;
      if (stored is! String) {
        throw VaultException('Invalid local vault record');
      }

      final parsed = _tryParseEnvelope(stored);
      if (parsed != null) {
        return await _openEnvelope(key, parsed);
      }

      // Migrate legacy Base64 records lazily after successful local recovery.
      final legacy = await _decryptLegacy(stored);
      final value = jsonDecode(legacy);
      await storeEncrypted(key, value);
      return value;
    } catch (e) {
      throw VaultException('Failed to retrieve encrypted data for key "$key": $e');
    }
  }

  @override
  Future<Uint8List> getEncryptedBytes(String key) async {
    try {
      final box = await _openBox();
      final data = box.get(key) as String?;
      return data == null ? Uint8List(0) : Uint8List.fromList(utf8.encode(data));
    } catch (e) {
      throw VaultException('Failed to get encrypted bytes for key "$key": $e');
    }
  }

  @override
  Future<void> storeMasterKey(String key) async {
    try {
      final box = await _openBox();
      // A caller-supplied passphrase is derived to a stable 256-bit key; the
      // plaintext passphrase itself is never stored.
      _masterKey = Uint8List.fromList(sha256.convert(utf8.encode(key)).bytes);
      _legacyMasterKeyText = null;
      await box.put(_masterKeyStorageKey, sycore.b64u(_masterKey!));
      await box.put(_formatStorageKey, _formatVersion);
    } catch (e) {
      throw VaultException('Failed to store local vault key: $e');
    }
  }

  @override
  Future<String?> getMasterKey() async {
    final key = await _getMasterKeyOrCreate();
    // Compatibility API: returns an encoded key representation, never the
    // caller's original passphrase.
    return sycore.b64u(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    try {
      final box = await _openBox();
      return box.keys
          .whereType<String>()
          .where((key) => key != _masterKeyStorageKey && key != _formatStorageKey)
          .toList();
    } catch (e) {
      throw VaultException('Failed to get local vault keys: $e');
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      final box = await _openBox();
      await box.delete(key);
    } catch (e) {
      throw VaultException('Failed to delete local vault key "$key": $e');
    }
  }

  @override
  Future<bool> exists(String key) async {
    final box = await _openBox();
    return box.containsKey(key);
  }

  @override
  Future<void> clear() async {
    try {
      final box = await _openBox();
      await box.clear();
      _masterKey = null;
      _legacyMasterKeyText = null;
    } catch (e) {
      throw VaultException('Failed to clear local vault: $e');
    }
  }

  Future<Uint8List> _getMasterKeyOrCreate() async {
    final cached = _masterKey;
    if (cached != null) return cached;

    final box = await _openBox();
    final stored = box.get(_masterKeyStorageKey) as String?;
    if (stored != null) {
      // Old versions stored standard Base64, newer versions use Base64URL.
      final decoded = _decodeAnyBase64(stored);
      if (decoded.length == 32) {
        _masterKey = decoded;
        return decoded;
      }
    }

    final generated = sycore.randomBytes(32);
    _masterKey = generated;
    _legacyMasterKeyText = null;
    await box.put(_masterKeyStorageKey, sycore.b64u(generated));
    await box.put(_formatStorageKey, _formatVersion);
    return generated;
  }

  Uint8List _aadFor(String key) => sycore.aad(
        kind: 'local_vault',
        projectId: 'systep',
        domain: 'reflection',
        resourceId: key,
        ownerId: 'device',
        version: 1,
      );

  Map<String, dynamic>? _tryParseEnvelope(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map &&
          decoded['v'] == 1 &&
          decoded['alg'] == 'AES-256-GCM' &&
          decoded['nonce'] is String &&
          decoded['sealed'] is String) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Legacy value: handled below.
    }
    return null;
  }

  Future<dynamic> _openEnvelope(String key, Map<String, dynamic> envelope) async {
    final masterKey = await _getMasterKeyOrCreate();
    final plain = await sycore.aeadOpen(
      key: masterKey,
      nonce: sycore.unb64u(envelope['nonce'] as String),
      sealed: sycore.unb64u(envelope['sealed'] as String),
      aad: _aadFor(key),
    );
    return jsonDecode(utf8.decode(plain));
  }

  Future<String> _decryptLegacy(String ciphertext) async {
    final legacyKey = _legacyMasterKeyText;
    if (legacyKey == null) {
      throw VaultException('Legacy local vault key is unavailable');
    }
    try {
      final plain = utf8.decode(base64Decode(ciphertext));
      if (!plain.endsWith(':$legacyKey')) {
        throw VaultException('Legacy local vault authentication failed');
      }
      return plain.substring(0, plain.length - legacyKey.length - 1);
    } catch (e) {
      throw VaultException('Legacy local vault migration failed: $e');
    }
  }

  Uint8List _decodeAnyBase64(String value) {
    try {
      return sycore.unb64u(value);
    } catch (_) {
      return Uint8List.fromList(base64Decode(value));
    }
  }
}
