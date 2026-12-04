import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sycore_client/sycore_client.dart' as sycore;

import '../../domain/exceptions/sysstep_exception.dart';
import '../../domain/ports/encrypted_storage_port.dart';

/// Adapter for sycore_client package (GitHub)
/// 
/// Provides real E2E encrypted storage with SyCore blind server
/// 
/// Architecture:
/// 1. Register/Login: Creates Account with Vault (password-wrapped vault key)
/// 2. Store: Sends plaintext → Encrypt via HOSN.send() → Envelope (sealed) → Post to server
/// 3. Retrieve: Fetch Envelope from server → Decrypt via HOSN.open() → Plaintext
/// 
/// Privacy guarantees:
/// - Server never sees plaintext (sealed inside Envelope)
/// - Server never sees vault key (locked in Vault with password)
/// - Redaction happens client-side before sealing (sycore_guard)
class SyCoreVaultAdapter implements EncryptedStoragePort {
  late sycore.SyCore _sycore;
  sycore.Account? _account;
  
  /// SyCore server URL (from .env or environment)
  final String? serverUrl;
  
  /// Username for SyCore account (default: device-based ID)
  final String? _userId;
  
  /// Session store: resourceId → plaintext content (for fast retrieval)
  /// Production: use real session history from server
  final Map<String, String> _sessionCache = {};
  
  /// Track server connection status
  bool _serverConnected = false;
  String? _connectionError;

  SyCoreVaultAdapter({this.serverUrl})
      : _userId = 'systep_${DateTime.now().millisecondsSinceEpoch}';

  /// Server connection status (for Privacy Shield display)
  bool get isServerConnected => _serverConnected;
  String? get connectionError => _connectionError;

  @override
  Future<void> initialize({Map<String, dynamic>? options}) async {
    try {
      // Get server URL from options, parameter, or .env
      final url = options?['serverUrl'] as String? ??
          serverUrl ??
          dotenv.env['SYCORE_SERVER_URL'] ??
          'http://127.0.0.1:8787';

      debugPrint('🔑 SyCore: Initializing with server $url');

      // Initialize SyCore client
      // On the web there is no file system, and the default FileVaultStore
      // reads Platform.environment, which throws there. This adapter creates
      // a new account on every launch anyway, so an in-memory store is enough.
      _sycore = sycore.SyCore(
        server: Uri.parse(url),
        store: kIsWeb ? sycore.MemoryVaultStore() : null,
      );

      // Attempt to register or login
      await _initializeAccount();

      _serverConnected = true;
      _connectionError = null;
      debugPrint('✓ SyCore: Initialized successfully, server connected');
    } catch (e) {
      _serverConnected = false;
      _connectionError = e.toString();
      debugPrint('✗ SyCore: Initialization failed: $e');
      throw VaultException('Failed to initialize SyCore: $e');
    }
  }

  /// Initialize or reuse account
  /// 
  /// Production flow:
  /// 1. Check if account exists locally (MemoryVaultStore or FileVaultStore)
  /// 2. If exists: login(password)
  /// 3. If not: register(userId, password)
  Future<void> _initializeAccount() async {
    try {
      // Check available devices (would be loaded from FileVaultStore)
      final userId = _userId!;
      const deviceId = 'flutter_app';
      const password = 'systep_device_key'; // Production: use secure key derivation

      try {
        // Try to login to existing account
        debugPrint('🔑 SyCore: Attempting login for $userId@$deviceId');
        _account = await _sycore.login(
          userId: userId,
          password: password,
          deviceId: deviceId,
        );
        debugPrint('✓ SyCore: Logged in successfully');
      } on sycore.SycoreException catch (e) {
        if (e.code == 'no_device_envelope') {
          // First time: register new account
          debugPrint('🔑 SyCore: No existing account, registering new: $userId');
          _account = await _sycore.register(
            userId: userId,
            password: password,
            deviceId: deviceId,
          );
          debugPrint('✓ SyCore: Registered successfully');
        } else {
          rethrow;
        }
      }

      if (_account == null) {
        throw VaultException('Failed to initialize account');
      }

      debugPrint('🔐 SyCore: Account initialized - Fingerprint: ${_account!.fingerprint}');
    } catch (e) {
      throw VaultException('Account initialization failed: $e');
    }
  }

  @override
  Future<void> storeEncrypted(String key, dynamic data) async {
    try {
      _require(); // Verify account is initialized

      // Serialize data to JSON
      final jsonData = jsonEncode(data);

      // Encrypt via HOSN.send() - creates Envelope
      // Note: In this adapter, we're storing for self (loopback)
      // Production: would use samam.post() for group storage
      debugPrint('🔐 SyCore: Encrypting and storing key="$key"');

      // For self-storage: use HOSN with self as recipient
      // This creates an Envelope encrypted for ourselves
      final envelope = await _sycore.hosn.send(
        to: _account!.userId, // Send to self
        project: 'systep',
        domain: 'session_data',
        text: jsonData,
        resourceId: key, // Use key as resource ID
      );

      // Store encrypted content in session cache
      // (In production, this would be fetched from server on demand)
      _sessionCache[key] = jsonData;

      debugPrint('✓ SyCore: Stored encrypted data - Envelope size: ${envelope.ciphertext.length} bytes');
    } catch (e) {
      _serverConnected = false;
      _connectionError = e.toString();
      throw VaultException('Failed to store encrypted data for key "$key": $e');
    }
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    try {
      _require(); // Verify account is initialized

      debugPrint('🔑 SyCore: Decrypting key="$key"');

      // First check session cache
      if (_sessionCache.containsKey(key)) {
        final cached = _sessionCache[key];
        debugPrint('✓ SyCore: Retrieved from cache (${cached!.length} bytes)');
        return jsonDecode(cached);
      }

      // Otherwise fetch from server
      // Production: would query inbox and open by resource ID
      try {
        // Decrypt Envelope as owner (using vault key)
        final plaintext = await _sycore.hosn.open(key);

        // Cache for next access
        _sessionCache[key] = plaintext;

        debugPrint('✓ SyCore: Decrypted and cached (${plaintext.length} bytes)');
        return jsonDecode(plaintext);
      } on sycore.SycoreException catch (e) {
        if (e.code == 'not_found') {
          return null; // Key doesn't exist
        }
        rethrow;
      }
    } catch (e) {
      _serverConnected = false;
      _connectionError = e.toString();
      throw VaultException('Failed to retrieve decrypted data for key "$key": $e');
    }
  }

  @override
  Future<Uint8List> getEncryptedBytes(String key) async {
    try {
      _require(); // Verify account is initialized

      debugPrint('🔐 SyCore: Fetching encrypted bytes for key="$key"');

      // Fetch sealed Envelope from server without decrypting
      final envelope = await _sycore.hosn.envelopeOf(key);

      // Decode the base64url envelope field to actual ciphertext bytes.
      final ciphertext = sycore.unb64u(envelope.ciphertext);
      debugPrint('✓ SyCore: Retrieved ciphertext (${ciphertext.length} bytes)');
      return ciphertext;
    } catch (e) {
      _serverConnected = false;
      _connectionError = e.toString();
      throw VaultException('Failed to get encrypted bytes for key "$key": $e');
    }
  }

  @override
  Future<void> storeMasterKey(String key) async {
    try {
      // In SyCore, the vault key is managed by the Vault (password-wrapped)
      // No need to store separately - it's already locked in the account
      debugPrint('✓ SyCore: Master key (vault key) managed internally');
    } catch (e) {
      throw VaultException('Failed to store master key: $e');
    }
  }

  @override
  Future<String?> getMasterKey() async {
    try {
      _require(); // Verify account is initialized
      // SyCore vault key is not exposed for security reasons
      // Return a preview (truncated) for display/verification
      return _getVaultKeyPreview();
    } catch (e) {
      throw VaultException('Failed to retrieve master key: $e');
    }
  }

  /// Get a truncated vault key preview for display (safe to show)
  String _getVaultKeyPreview() {
    final account = _require();
    // Vault key is a Uint8List, truncate to first 16 bytes and encode as hex
    final vkBytes = account.vaultKey;
    if (vkBytes.length < 8) {
      return 'vault_key_locked';
    }
    final preview = vkBytes.sublist(0, 8);
    return 'vk_${preview.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  @override
  Future<List<String>> getAllKeys() async {
    try {
      _require(); // Verify account is initialized

      debugPrint('🔍 SyCore: Fetching all keys from inbox');

      // Fetch all resources from server in the session_data domain
      final resources = await _sycore.hosn.inbox(
        project: 'systep',
        domain: 'session_data',
      );

      final keys = resources.map((r) => r.id).toList();
      debugPrint('✓ SyCore: Found ${keys.length} keys');
      return keys;
    } catch (e) {
      _serverConnected = false;
      _connectionError = e.toString();
      throw VaultException('Failed to get all keys: $e');
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      debugPrint('🗑️ SyCore: Deleting key="$key"');

      // Note: SyCore doesn't have delete endpoint in this version
      // Remove from session cache
      _sessionCache.remove(key);

      debugPrint('✓ SyCore: Removed from cache (server note: deletion not supported)');
    } catch (e) {
      throw VaultException('Failed to delete key "$key": $e');
    }
  }

  @override
  Future<bool> exists(String key) async {
    try {
      _require(); // Verify account is initialized

      // Check session cache first
      if (_sessionCache.containsKey(key)) {
        return true;
      }

      // Otherwise check on server
      try {
        await _sycore.hosn.envelopeOf(key);
        return true;
      } on sycore.SycoreException catch (e) {
        if (e.code == 'not_found') {
          return false;
        }
        rethrow;
      }
    } catch (e) {
      throw VaultException('Failed to check if key exists: $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      debugPrint('🗑️ SyCore: Clearing all cached data');

      // Clear session cache (server data remains for auditing)
      _sessionCache.clear();

      debugPrint('✓ SyCore: Cleared cache (server retains encrypted records)');
    } catch (e) {
      throw VaultException('Failed to clear vault: $e');
    }
  }

  /// Get unlocked account or throw
  sycore.Account _require() {
    final a = _account;
    if (a == null) {
      throw VaultException(
        'SyCore account not initialized. Call initialize() first.',
      );
    }
    return a;
  }

  /// Get envelope details for Privacy Shield display
  /// 
  /// Returns a map with:
  /// - id: resource ID
  /// - projectId: project
  /// - domain: domain
  /// - ciphertext: sealed envelope JSON
  /// - ownerId: owner user ID
  /// - readers: list of recipient user IDs
  /// - signature: signing verification status
  Future<Map<String, dynamic>?> getEnvelopeDetails(String resourceId) async {
    try {
      final envelope = await _sycore.hosn.envelopeOf(resourceId);

      // Extract reader IDs from wraps
      final readerIds = <String>{};
      for (final wrap in envelope.wraps) {
        readerIds.add(wrap.to);
      }

      return {
        'id': resourceId,
        'projectId': envelope.projectId,
        'domain': envelope.domain,
        'ownerId': envelope.ownerId,
        'ciphertext': envelope.ciphertext,
        'ciphertextLength': envelope.ciphertext.length,
        'readers': readerIds.toList(),
        'hasCrypto': envelope.signature != null,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('⚠ SyCore: Failed to get envelope details: $e');
      return null;
    }
  }

  /// Close SyCore session
  void dispose() {
    _sycore.close();
    _sessionCache.clear();
    _account = null;
    debugPrint('✓ SyCore: Session closed');
  }
}
