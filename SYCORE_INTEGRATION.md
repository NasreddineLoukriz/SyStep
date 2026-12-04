# SyCore Real Integration Guide

## Overview

SyStep now uses **real SyCore APIs** for end-to-end encrypted communication with a blind server. This replaces the previous Hive-only local storage with a true privacy-preserving architecture.

## Architecture

```
User Input 
    ↓
1. REDACTION (sycore_guard) 
    ├─ Original text: "I'm Ahmed, CCP 1234567890, in Riyadh"
    └─ Redacted: "I'm [PERSON_1], CCP [ID_1], in [LOCATION_1]"
    
    ↓
    
2. DIALOGUE (Gemini API)
    ├─ Input: Redacted text only
    ├─ Output: Empathetic response
    └─ No PII exposed to external APIs
    
    ↓
    
3. ENCRYPTION (SyCore HOSN)
    ├─ Plaintext: Redacted input + Gemini response
    ├─ Encrypt: sycore_client.hosn.send()
    └─ Output: Envelope (sealed, server can't read)
    
    ↓
    
4. STORAGE (SyCore blind server)
    ├─ POST /v1/resources with encrypted Envelope
    ├─ Server stores: Ciphertext only (no plaintext)
    └─ Server never sees: Vault key, plaintext, or identity
    
    ↓
    
5. RETRIEVAL (SyCore HOSN)
    ├─ Fetch: sycore_client.hosn.inbox()
    ├─ Decrypt: sycore_client.hosn.open() → plaintext
    └─ Cache: Local session cache for fast access
```

## Configuration

### Environment Variables (.env)

```env
# SyCore server URL (from .env file)
SYCORE_SERVER_URL=http://127.0.0.1:8787  # Local development
# SYCORE_SERVER_URL=https://blind.example.com  # Production

# Gemini API key
GEMINI_API_KEY=your_gemini_api_key_here
```

**Important**: `.env` is loaded in `main.dart` via `flutter_dotenv`:
```dart
await dotenv.load(fileName: '.env');
```

## Service Locator Configuration

In `lib/core/infrastructure/config/service_locator.dart`:

```dart
// Real adapters by default (priority order):
1. SycoreGuardAdapter (redaction)
2. SyCoreVaultAdapter (encryption + server sync)
3. GeminiDialogueAdapter (empathetic dialogue)

// Fallback adapters (if real adapters fail):
1. LocalFallbackGuardAdapter
2. LocalFallbackVaultAdapter
3. LocalDialogueEngine
```

To use local fallback for development:
```dart
await setupServiceLocator(useLocalFallback: true);
```

## SyCoreVaultAdapter API

### Core Methods

#### `initialize({Map<String, dynamic>? options})`
- Loads SyCore server URL from `.env` or options
- Registers or logs in account (first time vs. returning user)
- Establishes server connection
- Sets `_serverConnected` flag for Privacy Shield display

**Example**:
```dart
final vault = SyCoreVaultAdapter();
await vault.initialize(); // Uses SYCORE_SERVER_URL from .env
```

#### `storeEncrypted(String key, dynamic data)`
- Serializes data to JSON
- Sends to `sycore.hosn.send(to: userId, ...)`
- Returns `Envelope` (sealed) posted to `/v1/resources`
- Caches plaintext locally for fast retrieval

**Example**:
```dart
await vault.storeEncrypted('session_123', {
  'original': 'I have diabetes',
  'redacted': 'I have [HEALTH_1]',
  'response': 'That sounds challenging...'
});
```

**Server sees**: Ciphertext only (Envelope)
**Local cache**: Plaintext (for fast UI refresh)

#### `retrieveDecrypted(String key)`
- Checks local cache first (fast path)
- If not cached: fetches Envelope from `/v1/resources/{resourceId}`
- Decrypts via `sycore.hosn.open(key)` using vault key
- Returns plaintext JSON

**Example**:
```dart
final data = await vault.retrieveDecrypted('session_123');
print(data['response']); // "That sounds challenging..."
```

#### `getEncryptedBytes(String key)`
- Returns raw ciphertext bytes of sealed Envelope
- Used by Privacy Shield to display encryption proof

**Example**:
```dart
final ciphertext = await vault.getEncryptedBytes('session_123');
// Display: "aGVsbG8gd29ybGQ=" (base64-encoded sealed data)
```

#### `getAllKeys()`
- Queries server via `sycore.hosn.inbox()` in `systep:session_data` domain
- Returns list of resource IDs (keys)

**Example**:
```dart
final keys = await vault.getAllKeys();
// Returns: ['session_123', 'session_124', ...]
```

### Properties

#### `bool isServerConnected`
- Read-only flag indicating if server connection succeeded
- Used by Privacy Shield to show connection status

```dart
if (vault.isServerConnected) {
  // Show: "متصل بخادم SyCore 🔐"
} else {
  // Show: "وضع محلي 🔌"
}
```

#### `String? connectionError`
- Read-only error message if connection failed
- Useful for debugging initialization issues

```dart
if (!vault.isServerConnected) {
  debugPrint('Error: ${vault.connectionError}');
}
```

## Privacy Shield Tab Integration

Located in: `lib/features/privacy/presentation/screens/privacy_shield_tab_screen.dart`

### Real Connection Status Display

```dart
// Shows green indicator if connected to server
Icon(
  _isServerConnected ? Icons.cloud_done : Icons.cloud_off,
  color: _isServerConnected ? Colors.green : Colors.orange,
)

// Displays actual server URL from .env
Text(_serverUrl) // e.g., "http://127.0.0.1:8787"
```

### Data Journey Column

Shows three stages of data:
1. **Original** (Green): Full user input before redaction
2. **Redacted** (Orange): PII removed, safe for Gemini
3. **Encrypted** (Blue): Sealed Envelope, unreadable to server

## SyCore API Reference

### Account Lifecycle

```dart
// Register new account (first time)
final account = await sycore.register(
  userId: 'systep_1234567890',
  password: 'systep_device_key',
  deviceId: 'flutter_app',
);

// Login existing account (returning user)
final account = await sycore.login(
  userId: 'systep_1234567890',
  password: 'systep_device_key',
  deviceId: 'flutter_app',
);

// Account properties
account.userId            // 'systep_1234567890'
account.deviceId          // 'flutter_app'
account.fingerprint       // Human-readable fingerprint for verification
account.vaultKey          // Uint8List (locked in vault, password-protected)
```

### HOSN Feature (Two-reader encryption)

```dart
// Encrypt for self (store-retrieve pattern)
final envelope = await sycore.hosn.send(
  to: account.userId,  // Self
  project: 'systep',
  domain: 'session_data',
  text: jsonEncode(sessionData),
  resourceId: 'session_123',
);
// Envelope posted to: POST /v1/resources
// Server stores: { clearance: 'E2EE', envelope: { ... } }

// Fetch inbox (all readable messages)
final resources = await sycore.hosn.inbox(
  project: 'systep',
  domain: 'session_data',
);
// Returns: List<ResourceMeta> with id, projectId, domain, ownerId, readers

// Decrypt message (as owner)
final plaintext = await sycore.hosn.open('session_123');
// Uses: account.vaultKey (owner wrap) to unlock content key
```

### Envelope Structure

```dart
class Envelope {
  String id;                    // Resource ID
  String projectId;             // 'systep'
  String domain;                // 'session_data'
  String ownerId;               // User who created it
  int version;                  // Always 1
  String nonce;                 // Base64url-encoded random nonce
  String ciphertext;            // Base64url-encoded AES-256-GCM ciphertext
  List<WrappedKey> wraps;       // Reader wrappings (1 owner + N recipients)
  String? signature;            // Optional signing (null for E2EE)
}

// WrappedKey: how each reader can decrypt
class WrappedKey {
  String to;        // Reader user ID
  String kind;      // 'owner' or 'recipient'
  String epk;       // Owner's ephemeral X25519 public key
  String nonce;     // Nonce for key wrap
  String ct;        // Sealed content key
}
```

## Privacy Guarantees

### What the Server Sees
- ✅ Project ID, domain, resource ID, owner ID (metadata only)
- ✅ Ciphertext (sealed, encrypted)
- ✅ Wrapped reader keys (encrypted)
- ✅ Audit log (who accessed what, when)

### What the Server CANNOT See
- ❌ Vault key (locked with password in account envelope)
- ❌ Plaintext (sealed inside Envelope)
- ❌ Redaction map (stays local only)
- ❌ Identity keys (never transmitted)
- ❌ Content key (locked in reader wraps)

### Client-Side Security
- **Redaction**: Happens before any external service (Gemini, server)
- **Encryption**: Done client-side only, never in transit
- **Key Management**: Vault key never leaves device
- **Offline Mode**: LocalFallback works without internet

## Error Handling

### SyCoreException

```dart
try {
  await vault.initialize();
} on SycoreException catch (e) {
  switch (e.code) {
    case 'locked':
      print('Account not initialized');
    case 'no_device_envelope':
      print('First time setup needed');
    case 'wrong_password':
      print('Password mismatch (should not happen in app)');
    case 'identity_mismatch':
      print('Server has different public keys (security warning)');
    case 'unknown_group':
      print('Group not found locally');
    default:
      print('Error: ${e.message}');
  }
}
```

### VaultException (from SyCoreVaultAdapter)

```dart
try {
  await vault.storeEncrypted('key', data);
} on VaultException catch (e) {
  print('Storage failed: ${e.message}');
  vault.isServerConnected = false;
  vault.connectionError = e.toString();
}
```

## Development Workflow

### 1. Local Development (No Server)
```dart
// Use local fallback
await setupServiceLocator(useLocalFallback: true);

// Or set .env
SYCORE_SERVER_URL=http://localhost:9999  # Non-existent server
```

### 2. With Local SyCore Server
```dart
# Start SyCore blind server locally
docker run -p 8787:8787 sycore/blind-server

# .env
SYCORE_SERVER_URL=http://127.0.0.1:8787
```

### 3. Production Deployment
```dart
# .env (from secrets manager)
SYCORE_SERVER_URL=https://blind.example.com
GEMINI_API_KEY=<secret>

# Build and deploy
flutter build apk --release
```

## Testing

### Unit Tests
```dart
test('SyCoreVaultAdapter stores and retrieves encrypted data', () async {
  final vault = SyCoreVaultAdapter();
  await vault.initialize(); // Requires running server or useLocalFallback=true
  
  await vault.storeEncrypted('test_key', {'message': 'hello'});
  final retrieved = await vault.retrieveDecrypted('test_key');
  
  expect(retrieved['message'], 'hello');
});
```

### Manual Testing
1. **Start app**: `flutter run`
2. **Input dialogue**: Type a message in Evening Tab
3. **Check redaction**: Message should show redacted (orange)
4. **Check encryption**: Privacy Shield should show encrypted (blue)
5. **Check server**: Watch logs for `POST /v1/resources` or fallback message
6. **Check persistence**: Restart app, dialogue should still be there

## Troubleshooting

### "No MaterialLocalizations found"
- Already fixed in Flutter 3.50+
- Using `material_ui` delegates properly

### Server connection fails
1. Check `.env` file exists and `SYCORE_SERVER_URL` is correct
2. Check server is running: `telnet 127.0.0.1 8787`
3. Check firewall: `sudo ufw allow 8787`
4. Check logs: `flutter run -v`

### Data not persisting
1. Check adapter is real (not LocalFallback): `debugPrint` in service_locator
2. Check vault key was saved: `vault.getMasterKey()`
3. Check all keys: `vault.getAllKeys()`

### Performance slow
1. Session cache should make retrieval fast (< 10ms)
2. First retrieval from server takes longer
3. Consider batch fetching: `hosn.inbox()` loads all keys at once

## Future Improvements

- [ ] File-based VaultStore (persist account locally)
- [ ] Group messaging (SAMAM feature)
- [ ] Public posts (JAHR feature)
- [ ] Add second device (multi-device support)
- [ ] Change password (key rotation)
- [ ] Integration tests with real server
- [ ] Performance profiling
- [ ] Offline queue (sync when online)

## References

- [SyCore GitHub](https://github.com/NasreddineLoukriz/SyCore)
- [SyCore Specification](https://github.com/NasreddineLoukriz/SyCore/blob/main/SPEC.md)
- [SyCore Packages](https://github.com/NasreddineLoukriz/SyCore/tree/main/packages)
  - `sycore_client` - SDK for Flutter/Dart
  - `sycore_core` - Cryptography primitives
  - `sycore_blind` - Blind server implementation
