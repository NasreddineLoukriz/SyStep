import 'dart:typed_data';

/// Abstract port for encrypted local storage
/// Wraps SyCore + VaultFeature or local fallback
abstract class EncryptedStoragePort {
  /// Initialize with account (SyCore account or local setup)
  Future<void> initialize({Map<String, dynamic>? options});

  /// Stores data encrypted (AES-256-GCM via aeadSeal)
  Future<void> storeEncrypted(String key, dynamic data);

  /// Retrieves decrypted data (via aeadOpen)
  Future<dynamic> retrieveDecrypted(String key);

  /// Returns raw encrypted bytes (Envelope format)
  Future<Uint8List> getEncryptedBytes(String key);

  /// Stores master key/passphrase
  Future<void> storeMasterKey(String key);

  /// Retrieves master key
  Future<String?> getMasterKey();

  /// Lists all stored keys
  Future<List<String>> getAllKeys();

  /// Deletes a key
  Future<void> delete(String key);

  /// Checks if key exists
  Future<bool> exists(String key);

  /// Clears all data
  Future<void> clear();
}
