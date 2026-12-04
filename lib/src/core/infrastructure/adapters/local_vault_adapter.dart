import 'dart:typed_data';
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/ports/encrypted_storage_port.dart';

/// LocalVaultAdapter provides encrypted local storage for development/testing
/// Uses Hive with simple encryption (not for production)
class LocalVaultAdapter implements EncryptedStoragePort {
  late Box<dynamic> _box;
  String? _masterKey;

  LocalVaultAdapter() {
    _initialize();
  }

  Future<void> _initialize() async {
    _box = await Hive.openBox('local_vault');
  }

  @override
  Future<void> initialize({Map<String, dynamic>? options}) async {
    // Local initialization complete
  }

  @override
  Future<void> storeEncrypted(String key, dynamic data) async {
    final masterKey = await _getMasterKeyOrCreate();
    final jsonData = jsonEncode(data);

    // Simple encryption for fallback (not for production)
    final encrypted = _encryptSimple(jsonData, masterKey);
    await _box.put(key, encrypted);
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    final encrypted = _box.get(key) as String?;
    if (encrypted == null) return null;

    final masterKey = await _getMasterKeyOrCreate();

    final plaintext = _decryptSimple(encrypted, masterKey);
    return jsonDecode(plaintext);
  }

  @override
  Future<Uint8List> getEncryptedBytes(String key) async {
    final data = _box.get(key);
    if (data == null) return Uint8List(0);
    return utf8.encode(data);
  }

  @override
  Future<void> storeMasterKey(String key) async {
    _masterKey = key;
  }

  @override
  Future<String?> getMasterKey() async {
    return _masterKey;
  }

  Future<String> _getMasterKeyOrCreate() async {
    _masterKey ??= DateTime.now().millisecondsSinceEpoch.toString();
    return _masterKey!;
  }

  @override
  Future<void> delete(String key) async {
    await _box.delete(key);
  }

  @override
  Future<bool> exists(String key) async {
    return _box.containsKey(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    return _box.keys.cast<String>().toList();
  }

  @override
  Future<void> clear() async {
    await _box.clear();
  }

  String _encryptSimple(String plaintext, String masterKey) {
    // Simple base64 encoding for fallback (not secure for production)
    return base64Encode(utf8.encode(plaintext));
  }

  String _decryptSimple(String ciphertext, String masterKey) {
    return utf8.decode(base64Decode(ciphertext));
  }
}
