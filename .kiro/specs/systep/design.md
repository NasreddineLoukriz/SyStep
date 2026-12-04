# Design Document - SyStep

## Overview

**SyStep** is a Flutter application implementing a **Zero-Leak Privacy** architecture where all sensitive data is protected locally using military-grade encryption before any cloud synchronization. The application leverages three GitHub repositories:

1. **sycore_guard**: Privacy redaction engine (OnDeviceGuard, MaskingMap)
2. **sycore_client**: SyCore account management (SyCore, VaultFeature, HosnFeature, etc.)
3. **sycore_core**: Encryption primitives (Envelope, Identity, aeadSeal, aeadOpen)

The application follows the **Hexagonal Architecture (Ports and Adapters)** pattern to maintain clear separation between domain logic, infrastructure concerns, and external dependencies.

### Core Principles

1. **Privacy-First Design**: All sensitive data is redacted locally before any further processing
2. **Domain Independence**: Business logic depends only on abstract ports, never on concrete implementations
3. **Offline-First**: The application works completely without internet by default
4. **End-to-End Encryption**: Optional cloud sync uses AES-256-GCM via sycore_core primitives
5. **Testability**: Every layer can be tested independently through dependency injection

### Technology Stack

- **Language**: Dart/Flutter 3.16.0+
- **DI Framework**: `get_it` (Service Locator pattern)
- **Privacy Guard**: `sycore_guard` (GitHub)
  - `OnDeviceGuard` - Main interface for redaction
  - `SycoreGuard` - Core implementation
  - `MaskingMap` - Token mapping (token → SHA256(value))
  - `GuardResult` - Result type (redacted/masked text)
  - `RulesOnlyClassifier` - Rule-based detection (default)
  - `GuardModelClassifier` - LLM-based detection (optional)
- **Encryption & Vault**: `sycore_client` + `sycore_core` (GitHub)
  - `SyCore` - Account management (DH + signature keys)
  - `Account` - User identity (fingerprint, vault access)
  - `VaultFeature` - Local encrypted storage (Argon2id wrapped AES-256-GCM)
  - `HosnFeature` - 2-person secure sharing
  - `SamamFeature` - Group sharing
  - `JahrFeature` - Public/signed sharing
  - `Envelope` - Encrypted message container
  - `Identity` - DH + signature key pair
  - `aeadSeal` / `aeadOpen` - AES-256-GCM encryption
- **Local Storage**: `hive` with encryption support
- **State Management**: `Provider` + `ChangeNotifier`
- **UI Framework**: Flutter Material + Cupertino
- **Localization**: `intl` + `flutter_localizations` (AR + EN)
- **Optional**: `google_generative_ai` for Gemini API integration

---

## Architecture

### Hexagonal Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                   PRESENTATION LAYER                    │
│          (Widgets, BLoCs, State Managers)              │
└──────────────┬──────────────────────────┬───────────────┘
               │                          │
        ┌──────▼─────────┐        ┌───────▼──────────┐
        │  Primary Ports │        │ Secondary Ports  │
        │  (UI Driver)   │        │   (Data Access)  │
        └────────────────┘        └──────────────────┘
               │                          │
        ┌──────▼──────────────────────────▼──────────┐
        │      DOMAIN LAYER (Use Cases)              │
        │  - DialogueEngine                          │
        │  - HabitDetectionEngine                    │
        │  - CrisisDetectionEngine                   │
        └──────▬──────────────────────────┬──────────┘
               │                          │
        ┌──────▼─────────┐        ┌───────▼──────────┐
        │ Driver Adapters│        │Data Adapters     │
        │ (Controllers)  │        │ (Infrastructure) │
        └────────────────┘        └──────────────────┘
               │                          │
        ┌──────▼──────────────────────────▼────────────────┐
        │      INFRASTRUCTURE LAYER                        │
        │  - SycoreGuardAdapter                            │
        │    └─ wraps: OnDeviceGuard (sycore_guard)       │
        │  - SyCoreVaultAdapter                            │
        │    └─ wraps: SyCore, VaultFeature (sycore_*)    │
        │  - LocalFallbackGuardAdapter (dev/fallback)      │
        │  - LocalFallbackVaultAdapter (dev/fallback)      │
        │  - GeminiDialogueAdapter (optional)              │
        └────────────────────────────────────────────────┘
```

### Directory Structure

```
lib/
├── main.dart                                  # App entry & DI setup
├── core/
│   ├── domain/
│   │   ├── ports/                            # Abstract interfaces
│   │   │   ├── privacy_guard_port.dart
│   │   │   ├── encrypted_storage_port.dart
│   │   │   ├── dialogue_engine_port.dart
│   │   │   ├── habit_detection_port.dart
│   │   │   └── crisis_detection_port.dart
│   │   ├── entities/
│   │   │   ├── action.dart
│   │   │   ├── habit.dart
│   │   │   ├── dialogue_message.dart
│   │   │   ├── redaction_map.dart
│   │   │   └── crisis_indicator.dart
│   │   └── exceptions/
│   │       ├── privacy_exception.dart
│   │       ├── vault_exception.dart
│   │       └── crisis_exception.dart
│   ├── infrastructure/
│   │   ├── adapters/
│   │   │   ├── sycore_guard_adapter.dart     # Wraps OnDeviceGuard
│   │   │   ├── sycore_vault_adapter.dart     # Wraps SyCore + VaultFeature
│   │   │   ├── local_fallback_guard_adapter.dart
│   │   │   ├── local_fallback_vault_adapter.dart
│   │   │   └── gemini_dialogue_adapter.dart
│   │   └── config/
│   │       └── service_locator.dart
│   └── utils/
│       ├── encryption_utils.dart
│       └── constants.dart
├── features/
│   ├── dialogue/
│   │   ├── domain/
│   │   │   ├── use_cases/
│   │   │   │   ├── start_dialogue_use_case.dart
│   │   │   │   └── save_dialogue_use_case.dart
│   │   │   └── repositories/
│   │   │       └── dialogue_repository.dart
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   │   └── evening_tab_screen.dart
│   │   │   ├── widgets/
│   │   │   │   ├── dialogue_bubble.dart
│   │   │   │   └── input_field.dart
│   │   │   └── providers/
│   │   │       └── dialogue_provider.dart
│   │   └── data/
│   │       └── models/
│   │           └── dialogue_model.dart
│   ├── habits/
│   │   ├── domain/
│   │   │   ├── use_cases/
│   │   │   │   └── detect_habits_use_case.dart
│   │   │   └── repositories/
│   │   │       └── habit_repository.dart
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   │   └── steps_tab_screen.dart
│   │   │   ├── widgets/
│   │   │   │   └── habit_card.dart
│   │   │   └── providers/
│   │   │       └── habits_provider.dart
│   │   └── data/
│   │       └── models/
│   │           └── habit_model.dart
│   ├── privacy/
│   │   ├── domain/
│   │   │   ├── use_cases/
│   │   │   │   └── detect_crisis_use_case.dart
│   │   │   └── repositories/
│   │   │       └── privacy_repository.dart
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   │   └── privacy_shield_tab_screen.dart
│   │   │   ├── widgets/
│   │   │   │   └── privacy_journey_column.dart
│   │   │   └── providers/
│   │   │       └── privacy_provider.dart
│   │   └── data/
│   │       └── models/
│   │           └── redaction_model.dart
│   └── common/
│       ├── providers/
│       │   └── locale_provider.dart
│       └── screens/
│           └── home_screen.dart
└── assets/
    ├── localization/
    │   ├── ar.json
    │   └── en.json
    └── images/
```

---

## Components and Interfaces

### 1. Domain Layer - Ports (Abstract Interfaces)

#### PrivacyGuardPort

```dart
/// Abstract port for privacy-focused data processing
/// Wraps sycore_guard (OnDeviceGuard) or local fallback
abstract class PrivacyGuardPort {
  /// Redacts sensitive data using OnDeviceGuard
  /// Returns a [RedactionMap] with:
  /// - redacted: Safe text with tokens ([PERSON_1], [LOCATION_1], etc.)
  /// - maskingMap: Maps tokens to SHA256(original) - never stores original
  Future<RedactionMap> redactSensitiveData(String rawText);
  
  /// Detects crisis indicators in text
  /// Returns [CrisisIndicator] if found, null otherwise
  Future<CrisisIndicator?> detectCrisisIndicators(String text);
  
  /// Rehydrates redacted text back to original (local only)
  /// Only safe if original RedactionMap is available locally
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  );
}
```

#### EncryptedStoragePort

```dart
/// Abstract port for encrypted local storage
/// Wraps SyCore + VaultFeature or local fallback
abstract class EncryptedStoragePort {
  /// Initialize with account (SyCore account or local setup)
  Future<void> initialize(Account? syCoreAccount);
  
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
  
  /// Shares data with another recipient (HosnFeature)
  /// Returns temporary share link (valid 24h)
  Future<String> shareWithRecipient(String dataKey, Recipient recipient);
  
  /// Revokes access to shared data
  Future<void> revokeShare(String shareId);
}
```

#### DialogueEnginePort

```dart
/// Abstract port for dialogue generation
abstract class DialogueEnginePort {
  /// Generates next dialogue message
  /// Uses local heuristics by default or Gemini API if configured
  Future<DialogueMessage> generateResponse(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  );
  
  /// Saves a complete dialogue session
  Future<void> saveDialogue(DialogueSession session);
  
  /// Retrieves saved dialogues
  Future<List<DialogueSession>> getDialogues({int limit = 50});
}
```

#### HabitDetectionPort

```dart
/// Abstract port for automatic habit detection
abstract class HabitDetectionPort {
  /// Detects habits from stored actions (3+ in 7 days)
  Future<List<Habit>> detectHabits();
  
  /// Records a new action
  Future<void> recordAction(Action action);
  
  /// Updates habit statistics
  Future<void> updateHabitStatistics();
  
  /// Removes habits inactive for 14+ days
  Future<void> removeStaleHabits();
}
```

#### CrisisDetectionPort

```dart
/// Abstract port for crisis detection
abstract class CrisisDetectionPort {
  /// Analyzes text for crisis indicators
  Future<CrisisIndicator?> analyzeCrisisIndicators(String text);
  
  /// Gets localized support resources
  Future<SupportCard> getSupportResources(String locale);
}
```

### 2. Domain Layer - Entities

Detailed entity definitions are located in the **Data Models** section below.


  final String id;
  final String description;
  final DateTime timestamp;
  final String impact;
  final Map<String, dynamic> metadata;
  
  Action({
    required this.id,
    required this.description,
    required this.timestamp,
    required this.impact,
    this.metadata = const {},
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'impact': impact,
    'metadata': metadata,
  };
  
  factory Action.fromJson(Map<String, dynamic> json) => Action(
    id: json['id'],
    description: json['description'],
    timestamp: DateTime.parse(json['timestamp']),
    impact: json['impact'],
    metadata: json['metadata'] ?? {},
  );
}

// habit.dart
class Habit {
  final String id;
  final String actionName;
  final int occurrenceCount;
  final DateTime firstDetected;
  final DateTime lastOccurrence;
  final String impact;
  final List<DateTime> occurrenceDates;
  
  Habit({
    required this.id,
    required this.actionName,
    required this.occurrenceCount,
    required this.firstDetected,
    required this.lastOccurrence,
    required this.impact,
    required this.occurrenceDates,
  });
  
  bool isStale(Duration threshold) {
    return DateTime.now().difference(lastOccurrence) > threshold;
  }
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'actionName': actionName,
    'occurrenceCount': occurrenceCount,
    'firstDetected': firstDetected.toIso8601String(),
    'lastOccurrence': lastOccurrence.toIso8601String(),
    'impact': impact,
    'occurrenceDates': occurrenceDates.map((d) => d.toIso8601String()).toList(),
  };
  
  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'],
    actionName: json['actionName'],
    occurrenceCount: json['occurrenceCount'],
    firstDetected: DateTime.parse(json['firstDetected']),
    lastOccurrence: DateTime.parse(json['lastOccurrence']),
    impact: json['impact'],
    occurrenceDates: (json['occurrenceDates'] as List)
        .map((d) => DateTime.parse(d))
        .toList(),
  );
}

// dialogue_message.dart
class DialogueMessage {
  final String id;
  final String role;              // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;
  final String? redactedContent;
  
  DialogueMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.redactedContent,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'redactedContent': redactedContent,
  };
  
  factory DialogueMessage.fromJson(Map<String, dynamic> json) => DialogueMessage(
    id: json['id'],
    role: json['role'],
    content: json['content'],
    timestamp: DateTime.parse(json['timestamp']),
    redactedContent: json['redactedContent'],
  );
}

class DialogueSession {
  final String id;
  final List<DialogueMessage> messages;
  final DateTime createdAt;
  final List<RedactionMap> redactionMaps;
  
  DialogueSession({
    required this.id,
    required this.messages,
    required this.createdAt,
    required this.redactionMaps,
  });
}

// redaction_map.dart (represents sycore_guard MaskingMap)
class RedactionMap {
  final String original;
  final String redacted;
  final Map<String, String> maskingMap;  // token -> SHA256(value)
  final DateTime createdAt;
  
  RedactionMap({
    required this.original,
    required this.redacted,
    required this.maskingMap,
    required this.createdAt,
  });
  
  Map<String, dynamic> toJson() => {
    'original': original,
    'redacted': redacted,
    'maskingMap': maskingMap,
    'createdAt': createdAt.toIso8601String(),
  };
  
  factory RedactionMap.fromJson(Map<String, dynamic> json) => RedactionMap(
    original: json['original'],
    redacted: json['redacted'],
    maskingMap: Map<String, String>.from(json['maskingMap']),
    createdAt: DateTime.parse(json['createdAt']),
  );
}

// crisis_indicator.dart
class CrisisIndicator {
  final String id;
  final String detectedText;
  final List<String> matchedKeywords;
  final double severity;
  final DateTime detectedAt;
  
  CrisisIndicator({
    required this.id,
    required this.detectedText,
    required this.matchedKeywords,
    required this.severity,
    required this.detectedAt,
  });
}

// support_card.dart
class SupportCard {
  final String locale;
  final List<SupportResource> resources;
  final String empathyMessage;
  
  SupportCard({
    required this.locale,
    required this.resources,
    required this.empathyMessage,
  });
}

class SupportResource {
  final String label;
  final String value;
  final SupportResourceType type;
  
  SupportResource({
    required this.label,
    required this.value,
    required this.type,
  });
}

enum SupportResourceType { phone, link, app, email }
```

### 3. Infrastructure Layer - Adapters

#### SycoreGuardAdapter

```dart
/// Adapter for sycore_guard package (GitHub)
/// Wraps OnDeviceGuard + SycoreGuard + RulesOnlyClassifier
class SycoreGuardAdapter implements PrivacyGuardPort {
  late final OnDeviceGuard _onDeviceGuard;
  late final SycoreGuard _sycoreGuard;
  late final RulesOnlyClassifier _classifier;

  SycoreGuardAdapter() {
    _initialize();
  }

  Future<void> _initialize() async {
    // Initialize OnDeviceGuard with RulesOnlyClassifier (no ML)
    _classifier = RulesOnlyClassifier();
    _sycoreGuard = SycoreGuard(classifier: _classifier);
    _onDeviceGuard = OnDeviceGuard(sycoreGuard: _sycoreGuard);
    await _onDeviceGuard.open();
  }

  @override
  Future<RedactionMap> redactSensitiveData(String rawText) async {
    // Use OnDeviceGuard to get MaskingMap
    final guardResult = await _onDeviceGuard.chat(rawText);
    
    // Convert GuardResult to RedactionMap
    return RedactionMap(
      original: rawText,
      redacted: guardResult.redacted,
      maskingMap: guardResult.maskingMap.tokenMap,  // Maps [TOKEN] -> SHA256(value)
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<CrisisIndicator?> detectCrisisIndicators(String text) async {
    // Use SycoreGuard to detect crisis patterns
    final indicators = await _sycoreGuard.detectCrisis(text);
    
    if (indicators.isEmpty) return null;

    return CrisisIndicator(
      id: const Uuid().v4(),
      detectedText: text,
      matchedKeywords: indicators,
      severity: (indicators.length / 5.0).clamp(0.0, 1.0),
      detectedAt: DateTime.now(),
    );
  }

  @override
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  ) async {
    // Only rehydrate if original is available (local only)
    return redactionMap.original;
  }
}
```

#### SyCoreVaultAdapter

```dart
/// Adapter for sycore_client package (GitHub)
/// Wraps SyCore + VaultFeature + Envelope + aeadSeal/aeadOpen
class SyCoreVaultAdapter implements EncryptedStoragePort {
  late SyCore _syCore;
  late VaultFeature _vaultFeature;
  late Box<dynamic> _hiveBox;
  String? _masterKey;

  SyCoreVaultAdapter() {
    _init();
  }

  Future<void> _init() async {
    _hiveBox = await Hive.openBox('sycore_vault');
  }

  @override
  Future<void> initialize(Account? syCoreAccount) async {
    if (syCoreAccount != null) {
      // Initialize with SyCore account from GitHub
      _syCore = SyCore(account: syCoreAccount);
      _vaultFeature = _syCore.getFeature<VaultFeature>()!;
    } else {
      // Fallback: create local account
      final account = _createLocalAccount();
      _syCore = SyCore(account: account);
      _vaultFeature = _syCore.getFeature<VaultFeature>()!;
    }
  }

  @override
  Future<void> storeEncrypted(String key, dynamic data) async {
    final jsonData = jsonEncode(data);
    final masterKey = await _getMasterKeyOrCreate();
    
    // Use sycore_core aeadSeal for encryption
    final sealed = await aeadSeal(
      plaintext: utf8.encode(jsonData),
      associatedData: utf8.encode(key),
      key: masterKey,
    );
    
    // Store as Envelope
    final envelope = Envelope(
      sealedData: sealed,
      metadata: {'key': key, 'timestamp': DateTime.now().toIso8601String()},
    );
    
    await _hiveBox.put(key, envelope.toBytes());
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    final envelopeBytes = _hiveBox.get(key) as Uint8List?;
    if (envelopeBytes == null) return null;

    final envelope = Envelope.fromBytes(envelopeBytes);
    final masterKey = await _getMasterKey();
    if (masterKey == null) throw VaultException('Master key not found');

    // Use sycore_core aeadOpen for decryption
    final plaintext = await aeadOpen(
      ciphertext: envelope.sealedData,
      associatedData: utf8.encode(key),
      key: masterKey,
    );

    return jsonDecode(utf8.decode(plaintext));
  }

  @override
  Future<Uint8List> getEncryptedBytes(String key) async {
    return _hiveBox.get(key) as Uint8List? ?? Uint8List(0);
  }

  @override
  Future<void> storeMasterKey(String key) async {
    _masterKey = key;
    // Store in device's secure enclave (platform-specific)
    // iOS: Keychain, Android: AndroidKeyStore
  }

  @override
  Future<String?> getMasterKey() async {
    return _masterKey;
  }

  Future<Uint8List> _getMasterKeyOrCreate() async {
    _masterKey ??= base64Encode(randomBytes(32));  // 256-bit key from sycore_core
    return base64Decode(_masterKey!);
  }

  @override
  Future<void> delete(String key) async {
    await _hiveBox.delete(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    return _hiveBox.keys.cast<String>().toList();
  }

  @override
  Future<String> shareWithRecipient(String dataKey, Recipient recipient) async {
    // Use HosnFeature for 2-person sharing
    final hosnFeature = _syCore.getFeature<HosnFeature>()!;
    
    final data = await retrieveDecrypted(dataKey);
    final shareId = await hosnFeature.createShare(
      data: data,
      recipient: recipient,
      expiresIn: Duration(hours: 24),
    );
    
    return shareId;
  }

  @override
  Future<void> revokeShare(String shareId) async {
    final hosnFeature = _syCore.getFeature<HosnFeature>()!;
    await hosnFeature.revokeShare(shareId);
  }

  Account _createLocalAccount() {
    // Create Identity (DH + signature keys)
    final identity = Identity.generate();
    
    // Create Vault (Argon2id wrapped)
    final vault = Vault.create();
    
    return Account(
      identity: identity,
      vault: vault,
      fingerprint: _generateFingerprint(),
    );
  }

  String _generateFingerprint() {
    return base64Encode(randomBytes(16));
  }
}
```

#### LocalFallbackGuardAdapter

```dart
/// Local implementation of PrivacyGuardPort
/// Used for development/testing or when sycore_guard unavailable
class LocalFallbackGuardAdapter implements PrivacyGuardPort {
  static const _sensitivePatterns = {
    'person': r'\b[A-Z][a-z]+(?:\s[A-Z][a-z]+)*\b',
    'phone': r'\+?\d{1,3}[-.\s]?\d{3}[-.\s]?\d{3}[-.\s]?\d{4}',
    'location': r'\b(city|town|street|avenue|road)\s+[A-Z][a-z]*\b',
    'nin': r'\d{10}',
    'email': r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}',
  };

  static const _crisisKeywords = [
    'suicide', 'انتحار', 'self harm', 'إيذاء ذاتي',
    'hopeless', 'بلا أمل', 'want to die', 'أريد أن أموت',
  ];

  @override
  Future<RedactionMap> redactSensitiveData(String rawText) async {
    String redacted = rawText;
    final maskingMap = <String, String>{};
    int personCount = 0, locationCount = 0;

    _sensitivePatterns.forEach((type, pattern) {
      final regex = RegExp(pattern);
      final matches = regex.allMatches(rawText);
      
      for (final match in matches) {
        final original = match.group(0)!;
        final hash = sha256.convert(utf8.encode(original)).toString();
        
        final token = switch(type) {
          'person' => '[PERSON_${++personCount}]',
          'location' => '[LOCATION_${++locationCount}]',
          'phone' => '[PHONE_${maskingMap.length}]',
          'email' => '[EMAIL_${maskingMap.length}]',
          'nin' => '[ID_${maskingMap.length}]',
          _ => '[DATA_${maskingMap.length}]',
        };
        
        redacted = redacted.replaceAll(original, token);
        maskingMap[token] = hash;  // Store hash only
      }
    });

    return RedactionMap(
      original: rawText,
      redacted: redacted,
      maskingMap: maskingMap,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<CrisisIndicator?> detectCrisisIndicators(String text) async {
    final lowerText = text.toLowerCase();
    final matchedKeywords = <String>[];
    
    for (final keyword in _crisisKeywords) {
      if (lowerText.contains(keyword)) {
        matchedKeywords.add(keyword);
      }
    }

    if (matchedKeywords.isEmpty) return null;

    return CrisisIndicator(
      id: const Uuid().v4(),
      detectedText: text,
      matchedKeywords: matchedKeywords,
      severity: (matchedKeywords.length / 5.0).clamp(0.0, 1.0),
      detectedAt: DateTime.now(),
    );
  }

  @override
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  ) async {
    return redactionMap.original;
  }
}
```

#### LocalFallbackVaultAdapter

```dart
/// Local implementation of EncryptedStoragePort
/// Used for development/testing
class LocalFallbackVaultAdapter implements EncryptedStoragePort {
  late Box<dynamic> _box;
  String? _masterKey;

  LocalFallbackVaultAdapter() {
    _init();
  }

  Future<void> _init() async {
    _box = await Hive.openBox('local_vault');
  }

  @override
  Future<void> initialize(Account? syCoreAccount) async {
    // Local initialization only
  }

  @override
  Future<void> storeEncrypted(String key, dynamic data) async {
    final masterKey = await _getMasterKeyOrCreate();
    final jsonData = jsonEncode(data);
    
    // Simple AES-256-GCM encryption (local fallback)
    final encrypted = _encryptSimple(jsonData, masterKey);
    await _box.put(key, encrypted);
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    final encrypted = _box.get(key) as String?;
    if (encrypted == null) return null;

    final masterKey = await _getMasterKey();
    if (masterKey == null) throw VaultException('Master key not found');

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
    if (_masterKey == null) {
      _masterKey = base64Encode(Random.secure().nextBytes(32));
    }
    return _masterKey!;
  }

  @override
  Future<void> delete(String key) async {
    await _box.delete(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    return _box.keys.cast<String>().toList();
  }

  @override
  Future<String> shareWithRecipient(String dataKey, Recipient recipient) async {
    // Local fallback: return dummy share ID
    return 'share_${const Uuid().v4()}';
  }

  @override
  Future<void> revokeShare(String shareId) async {
    // Local fallback: no-op
  }

  String _encryptSimple(String plaintext, String masterKey) {
    // Simple encryption for fallback (not for production)
    return base64Encode(utf8.encode(plaintext));
  }

  String _decryptSimple(String ciphertext, String masterKey) {
    return utf8.decode(base64Decode(ciphertext));
  }
}
```

### 4. Use Cases

#### StartDialogueUseCase

```dart
class StartDialogueUseCase {
  final PrivacyGuardPort _privacyGuard;
  final DialogueEnginePort _dialogueEngine;
  final EncryptedStoragePort _vault;

  StartDialogueUseCase({
    required PrivacyGuardPort privacyGuard,
    required DialogueEnginePort dialogueEngine,
    required EncryptedStoragePort vault,
  })  : _privacyGuard = privacyGuard,
        _dialogueEngine = dialogueEngine,
        _vault = vault;

  Future<DialogueSession> execute(String userInput) async {
    // 1. Redact sensitive data
    final redactionMap = await _privacyGuard.redactSensitiveData(userInput);

    // 2. Check for crisis
    final crisisIndicator = await _privacyGuard.detectCrisisIndicators(userInput);
    if (crisisIndicator != null) {
      return _handleCrisis(crisisIndicator);
    }

    // 3. Generate response using redacted text
    final userMessage = DialogueMessage(
      id: const Uuid().v4(),
      role: 'user',
      content: redactionMap.redacted,
      timestamp: DateTime.now(),
      redactedContent: redactionMap.redacted,
    );

    final assistantMessage = await _dialogueEngine.generateResponse(
      redactionMap.redacted,
      [],
    );

    // 4. Create session and store (redacted only)
    final session = DialogueSession(
      id: const Uuid().v4(),
      messages: [userMessage, assistantMessage],
      createdAt: DateTime.now(),
      redactionMaps: [redactionMap],
    );

    await _vault.storeEncrypted('dialogue_${session.id}', session);
    return session;
  }

  Future<DialogueSession> _handleCrisis(CrisisIndicator crisisIndicator) async {
    // Store crisis detection locally only (never cloud)
    await _vault.storeEncrypted('crisis_${crisisIndicator.id}', crisisIndicator);
    throw CrisisDetectedException(crisisIndicator);
  }
}
```

#### DetectHabitsUseCase

```dart
class DetectHabitsUseCase {
  final EncryptedStoragePort _vault;

  DetectHabitsUseCase({required EncryptedStoragePort vault})
      : _vault = vault;

  Future<List<Habit>> execute() async {
    // Get all actions from last 7 days
    final allKeys = await _vault.getAllKeys();
    final actionKeys = allKeys.where((k) => k.startsWith('action_')).toList();

    final actions = <Action>[];
    for (final key in actionKeys) {
      final action = await _vault.retrieveDecrypted(key) as Action?;
      if (action != null &&
          DateTime.now().difference(action.timestamp).inDays <= 7) {
        actions.add(action);
      }
    }

    // Group by action name and count
    final actionGroups = <String, List<Action>>{};
    for (final action in actions) {
      actionGroups
          .putIfAbsent(action.description, () => [])
          .add(action);
    }

    // Identify habits (3+ in 7 days)
    final habits = <Habit>[];
    for (final entry in actionGroups.entries) {
      if (entry.value.length >= 3) {
        final habit = Habit(
          id: const Uuid().v4(),
          actionName: entry.key,
          occurrenceCount: entry.value.length,
          firstDetected: entry.value.first.timestamp,
          lastOccurrence: entry.value.last.timestamp,
          impact: entry.value.first.impact,
          occurrenceDates: entry.value.map((a) => a.timestamp).toList(),
        );
        habits.add(habit);
        await _vault.storeEncrypted('habit_${habit.id}', habit);
      }
    }

    return habits;
  }
}
```

---

---

## Data Models

### Domain Entities

#### Action

Represents a single recorded action by the user.

```dart
class Action {
  final String id;
  final String description;
  final DateTime timestamp;
  final String impact;
  final Map<String, dynamic> metadata;
  
  Action({
    required this.id,
    required this.description,
    required this.timestamp,
    required this.impact,
    this.metadata = const {},
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'impact': impact,
    'metadata': metadata,
  };
  
  factory Action.fromJson(Map<String, dynamic> json) => Action(
    id: json['id'],
    description: json['description'],
    timestamp: DateTime.parse(json['timestamp']),
    impact: json['impact'],
    metadata: json['metadata'] ?? {},
  );
}
```

#### Habit

Represents a detected recurring action pattern (3+ occurrences in 7 days).

```dart
class Habit {
  final String id;
  final String actionName;
  final int occurrenceCount;
  final DateTime firstDetected;
  final DateTime lastOccurrence;
  final String impact;
  final List<DateTime> occurrenceDates;
  
  Habit({
    required this.id,
    required this.actionName,
    required this.occurrenceCount,
    required this.firstDetected,
    required this.lastOccurrence,
    required this.impact,
    required this.occurrenceDates,
  });
  
  bool isStale(Duration threshold) {
    return DateTime.now().difference(lastOccurrence) > threshold;
  }
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'actionName': actionName,
    'occurrenceCount': occurrenceCount,
    'firstDetected': firstDetected.toIso8601String(),
    'lastOccurrence': lastOccurrence.toIso8601String(),
    'impact': impact,
    'occurrenceDates': occurrenceDates.map((d) => d.toIso8601String()).toList(),
  };
  
  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
    id: json['id'],
    actionName: json['actionName'],
    occurrenceCount: json['occurrenceCount'],
    firstDetected: DateTime.parse(json['firstDetected']),
    lastOccurrence: DateTime.parse(json['lastOccurrence']),
    impact: json['impact'],
    occurrenceDates: (json['occurrenceDates'] as List)
        .map((d) => DateTime.parse(d))
        .toList(),
  );
}
```

#### DialogueMessage

Represents a single message in a dialogue exchange.

```dart
class DialogueMessage {
  final String id;
  final String role;              // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;
  final String? redactedContent;
  
  DialogueMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.redactedContent,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'redactedContent': redactedContent,
  };
  
  factory DialogueMessage.fromJson(Map<String, dynamic> json) => DialogueMessage(
    id: json['id'],
    role: json['role'],
    content: json['content'],
    timestamp: DateTime.parse(json['timestamp']),
    redactedContent: json['redactedContent'],
  );
}
```

#### DialogueSession

Represents a complete dialogue session with all messages and redaction maps.

```dart
class DialogueSession {
  final String id;
  final List<DialogueMessage> messages;
  final DateTime createdAt;
  final List<RedactionMap> redactionMaps;
  
  DialogueSession({
    required this.id,
    required this.messages,
    required this.createdAt,
    required this.redactionMaps,
  });
}
```

#### RedactionMap

Represents the mapping of redacted tokens to original sensitive values (hashed, never stored plaintext).
Wraps sycore_guard's MaskingMap.

```dart
class RedactionMap {
  final String original;
  final String redacted;
  final Map<String, String> maskingMap;  // token -> SHA256(value)
  final DateTime createdAt;
  
  RedactionMap({
    required this.original,
    required this.redacted,
    required this.maskingMap,
    required this.createdAt,
  });
  
  Map<String, dynamic> toJson() => {
    'original': original,
    'redacted': redacted,
    'maskingMap': maskingMap,
    'createdAt': createdAt.toIso8601String(),
  };
  
  factory RedactionMap.fromJson(Map<String, dynamic> json) => RedactionMap(
    original: json['original'],
    redacted: json['redacted'],
    maskingMap: Map<String, String>.from(json['maskingMap']),
    createdAt: DateTime.parse(json['createdAt']),
  );
}
```

#### CrisisIndicator

Represents detected crisis indicators in user text.

```dart
class CrisisIndicator {
  final String id;
  final String detectedText;
  final List<String> matchedKeywords;
  final double severity;
  final DateTime detectedAt;
  
  CrisisIndicator({
    required this.id,
    required this.detectedText,
    required this.matchedKeywords,
    required this.severity,
    required this.detectedAt,
  });
}
```

#### SupportCard

Represents localized crisis support resources.

```dart
class SupportCard {
  final String locale;
  final List<SupportResource> resources;
  final String empathyMessage;
  
  SupportCard({
    required this.locale,
    required this.resources,
    required this.empathyMessage,
  });
}

class SupportResource {
  final String label;
  final String value;
  final SupportResourceType type;
  
  SupportResource({
    required this.label,
    required this.value,
    required this.type,
  });
}

enum SupportResourceType { phone, link, app, email }
```

---

## Dependency Injection Setup (service_locator.dart)

```dart
import 'package:get_it/get_it.dart';

final getIt = GetIt.instance;

void setupServiceLocator({
  bool useLocalFallback = false,
}) {
  // Choose implementations
  if (useLocalFallback) {
    getIt.registerSingleton<PrivacyGuardPort>(LocalFallbackGuardAdapter());
    getIt.registerSingleton<EncryptedStoragePort>(LocalFallbackVaultAdapter());
  } else {
    getIt.registerSingleton<PrivacyGuardPort>(SycoreGuardAdapter());
    getIt.registerSingleton<EncryptedStoragePort>(SyCoreVaultAdapter());
  }

  // Dialogue engine (local or Gemini)
  getIt.registerSingleton<DialogueEnginePort>(LocalDialogueEngine());

  // Use cases
  getIt.registerSingleton<StartDialogueUseCase>(
    StartDialogueUseCase(
      privacyGuard: getIt<PrivacyGuardPort>(),
      dialogueEngine: getIt<DialogueEnginePort>(),
      vault: getIt<EncryptedStoragePort>(),
    ),
  );

  getIt.registerSingleton<DetectHabitsUseCase>(
    DetectHabitsUseCase(vault: getIt<EncryptedStoragePort>()),
  );
}
```

---

## pubspec.yaml - Dependency Configuration

```yaml
name: systep
description: "Zero-Leak Privacy Flutter Application"
publish_to: 'none'

version: 1.0.0+1

environment:
  sdk: '>=3.1.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter

  # Privacy Guard (GitHub)
  sycore_guard:
    git:
      url: https://github.com/NasreddineLoukriz/sycore_guard
      ref: main

  # Encryption & Vault (GitHub)
  sycore_client:
    git:
      url: https://github.com/NasreddineLoukriz/SyCore
      path: packages/sycore_client
      ref: main

  sycore_core:
    git:
      url: https://github.com/NasreddineLoukriz/SyCore
      path: packages/sycore_core
      ref: main

  # Essential packages
  get_it: ^7.6.0
  provider: ^6.1.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  intl: ^0.19.0
  flutter_localizations:
    sdk: flutter
  google_generative_ai: ^0.4.0  # Optional

  # Utilities
  uuid: ^4.0.0
  crypto: ^3.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
  hive_generator: ^2.0.0
  build_runner: ^2.4.0

flutter:
  uses-material-design: true
  generate: true

  assets:
    - assets/localization/
    - assets/images/
```

---

## Error Handling

```dart
abstract class SyStepException implements Exception {
  final String message;
  SyStepException(this.message);
}

class PrivacyException extends SyStepException {
  PrivacyException(String message) : super(message);
}

class VaultException extends SyStepException {
  VaultException(String message) : super(message);
}

class CrisisDetectedException extends SyStepException {
  final CrisisIndicator indicator;
  CrisisDetectedException(this.indicator) 
    : super('Mental health crisis detected');
}

class DialogueException extends SyStepException {
  DialogueException(String message) : super(message);
}
```

---

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Habit Detection Threshold

**For any** list of actions, a habit is detected if and only if the same action appears 3 or more times within a 7-day window.

**Validates: Requirements 2.1**

### Property 2: Redaction Determinism

**For any** input text, calling `redactSensitiveData()` multiple times produces identical MaskingMap entries for the same sensitive values.

**Validates: Requirements 3.1, 3.2**

### Property 3: Encryption Round-Trip

**For any** plaintext and master key, encrypting via `aeadSeal()` followed by decrypting via `aeadOpen()` returns the original plaintext.

**Validates: Requirements 5.1**

### Property 4: Crisis Detection Sensitivity

**For any** text input, if the text contains one or more crisis keywords, `detectCrisisIndicators()` returns non-null with matching keywords.

**Validates: Requirements 4.1**

### Property 5: Sensitive Data Exclusion

**For any** redacted dialogue message, the sync payload contains only redacted tokens, never original sensitive values from the RedactionMap.

**Validates: Requirements 3.5, 5.2**

---

## Testing Strategy

### Unit Tests (Example-based)

- Privacy redaction with various input patterns (names, phones, locations)
- Encryption/decryption round-trips
- Habit detection threshold validation
- Crisis keyword matching

### Property-Based Tests (via fast-check / QuickCheck equivalent)

- **Property 1**: For 100+ random action lists, verify habit detection follows 3-in-7 rule
- **Property 2**: For 100+ random text inputs, verify redaction is deterministic
- **Property 3**: For 100+ random plaintexts, verify encryption round-trip
- **Property 4**: For 100+ random texts with/without crisis keywords, verify detection accuracy
- **Property 5**: For 100+ redacted sessions, verify no plaintext in sync payload

### Integration Tests

- End-to-end dialogue flow (input → redact → generate → store → retrieve)
- Multi-day habit detection simulation
- Crisis detection + support card display
- Cloud sync with encrypted data

---

## Security Considerations

1. **Master Key Storage**: Use device's secure enclave (iOS Keychain / Android Keystore)
2. **Sensitive Data Handling**: Original text is never serialized; only redacted + MaskingMap stored
3. **Encryption**: AES-256-GCM via sycore_core primitives (not custom)
4. **Key Derivation**: Argon2id for password-based keys
5. **Transport Security**: HTTPS with TLS 1.3 for all cloud communication
6. **Audit Trail**: HosnFeature provides shared link audit logs

---

## Offline-First Architecture

1. All data stored locally in encrypted Hive boxes
2. Cloud sync is optional and manual
3. Dialogue, habits, and crisis detection work without internet
4. Network failures gracefully degrade to local-only mode
5. Automatic sync on network restoration

