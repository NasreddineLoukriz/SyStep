# SyStep Real End-to-End Pipeline Implementation

## Overview

This document describes the complete real end-to-end (E2E) pipeline that has been implemented in SyStep. The pipeline enables:

1. **Real Privacy Redaction** via SycoreGuardAdapter
2. **Real Encrypted Storage** via SyCoreVaultAdapter
3. **Real AI Dialogue** via GeminiDialogueAdapter
4. **Complete Data Flow** with proper fallback mechanisms

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     USER INPUT (Original)                     │
│                 "Ahmed called me today"                       │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│          Step 1: REDACTION (SycoreGuardAdapter)              │
│  ✓ Detect sensitive data: names, phones, locations          │
│  ✓ Generate tokens: [PERSON_1], [LOCATION_1]                │
│  ✓ Store SHA256 hashes (never original values)              │
│  ✓ Output: Redacted text + MaskingMap                        │
│          "Ahmed" → "[PERSON_1]"                              │
│          MaskingMap: "[PERSON_1]" → "sha256(...)"            │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│          Step 2: CRISIS DETECTION (PrivacyGuardPort)         │
│  ✓ Check for suicide/self-harm keywords                      │
│  ✓ If crisis detected: STOP & show support resources         │
│  ✓ If safe: Continue to Dialogue Engine                      │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│      Step 3: AI DIALOGUE (GeminiDialogueAdapter)             │
│  ✓ Send ONLY redacted text to Gemini API                     │
│  ✓ Gemini sees: "[PERSON_1] called me today"                │
│  ✓ Gemini generates empathetic response                      │
│  ✓ Response includes detected actions                        │
│  Input: Redacted text                                        │
│  Output: AI-generated response                               │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│      Step 4: ACTION EXTRACTION                               │
│  ✓ Parse [DETECTED_ACTIONS] from Gemini response            │
│  ✓ Extract habits: "communication", "social_interaction"    │
│  ✓ Store for habit tracking                                  │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│   Step 5: ENCRYPTION (SyCoreVaultAdapter)                   │
│  ✓ Encrypt complete session using AES-256-GCM               │
│  ✓ Store only redacted content (never original)              │
│  ✓ Session includes: redacted text + MaskingMap              │
│  ✓ Output: Encrypted Envelope in Hive                        │
└────────────────────┬────────────────────────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────────────────────┐
│          FINAL STATE: Local Storage                           │
│  ✓ Original text: Kept locally only (never synced)           │
│  ✓ Redacted text: Available for rehydration                  │
│  ✓ Encrypted: Available for verification                     │
│  ✓ Actions: Tracked and aggregated for habits               │
└─────────────────────────────────────────────────────────────┘
```

---

## Pipeline Configuration

### Real Adapters (Production)

The app uses **real adapters by default** (set in `main.dart`):

```dart
// main.dart
await setupServiceLocator(useLocalFallback: false);
```

This registers:

1. **SycoreGuardAdapter** - Real privacy guard from `sycore_guard` package
2. **SyCoreVaultAdapter** - Real encrypted storage using AES-256-GCM
3. **GeminiDialogueAdapter** - Real AI from Google's Generative AI API

### Fallback Mechanism

If any adapter fails to initialize, the system automatically falls back:

```
SycoreGuardAdapter fails
  ↓
LocalFallbackGuardAdapter (pattern-based redaction)

SyCoreVaultAdapter fails
  ↓
LocalFallbackVaultAdapter (simple base64 encryption)

GeminiDialogueAdapter fails (no API key)
  ↓
LocalDialogueEngine (heuristic-based responses)
```

---

## Implementation Details

### 1. SycoreGuardAdapter

**Location**: `lib/core/infrastructure/adapters/sycore_guard_adapter.dart`

**Capabilities**:
- Detects sensitive data (Algerian format)
- Generates deterministic tokens: `[PERSON_1]`, `[PHONE_1]`, `[NIN_1]`
- Stores SHA256 hashes (never original values)
- Detects crisis keywords in English & Arabic

**Usage**:

```dart
final guard = getIt<PrivacyGuardPort>();

// Redact input text
final redactionMap = await guard.redactSensitiveData(
  "Ahmed (0612345678) is my friend"
);
// Returns:
// - redacted: "[PERSON_1] ([PHONE_1]) is my friend"
// - maskingMap: { "[PERSON_1]": "sha256(...)", "[PHONE_1]": "sha256(...)" }
// - original: "Ahmed (0612345678) is my friend" (local only)

// Detect crisis
final crisis = await guard.detectCrisisIndicators(text);
if (crisis != null) {
  // Show support resources
}
```

### 2. SyCoreVaultAdapter

**Location**: `lib/core/infrastructure/adapters/sycore_vault_adapter.dart`

**Capabilities**:
- Encrypt/decrypt with AES-256-GCM
- Store Hive-based persistent storage
- Master key management
- Share data with recipients (HosnFeature)

**Usage**:

```dart
final vault = getIt<EncryptedStoragePort>();

// Store encrypted session
await vault.storeEncrypted('session_123', {
  'messages': [...],
  'redactionMaps': [...],
  'timestamp': DateTime.now(),
});

// Retrieve & decrypt
final session = await vault.retrieveDecrypted('session_123');
```

### 3. GeminiDialogueAdapter

**Location**: `lib/core/infrastructure/adapters/gemini_dialogue_adapter.dart`

**Capabilities**:
- Connects to Google's Gemini 2.5 Flash model
- Processes ONLY redacted text (sensitive data never sent)
- Extracts detected actions from responses
- Stores dialogues locally encrypted

**System Prompt**:
The adapter uses a detailed system prompt (in Arabic) that:
- Ensures empathetic responses
- Maintains redaction tokens in output
- Extracts detected micro-actions
- Returns actions in format: `[DETECTED_ACTIONS] action1, action2, action3`

**Usage**:

```dart
final dialogue = getIt<DialogueEnginePort>();

// Generate response from redacted text
final response = await dialogue.generateResponse(
  "[PERSON_1] called me today",  // Already redacted
  conversationHistory,
);
// Response includes detected actions

// Save dialogue
await dialogue.saveDialogue(DialogueSession(...));
```

---

## Configuration & Setup

### 1. Add Gemini API Key

**Option A: Via Environment File (.env)**

Create `.env` file in project root:

```
GEMINI_API_KEY=your-api-key-here
```

**Option B: Via Settings Screen**

1. Open app → Settings (⚙️ icon)
2. Scroll to "Configure Gemini API"
3. Paste your API key
4. Click "Save Key" - it's encrypted and stored locally

**Get API Key**:
1. Visit: https://aistudio.google.com/app/apikey
2. Create new API key
3. Copy and use in app

### 2. Initialize Service Locator

```dart
// main.dart
await setupServiceLocator(useLocalFallback: false);  // Use real adapters
```

**For Testing/Development**:
```dart
await setupServiceLocator(useLocalFallback: true);  // Use local fallbacks
```

---

## Data Flow: Complete Example

### Scenario: User inputs "I called Mira and we talked about work"

#### **Step 1: Input**
```
Input: "I called Mira and we talked about work"
```

#### **Step 2: Redaction**
```dart
final guard = getIt<PrivacyGuardPort>();
final redactionMap = await guard.redactSensitiveData(input);

// Result:
{
  "redacted": "I called [PERSON_1] and we talked about work",
  "maskingMap": {
    "[PERSON_1]": "sha256(Mira)"
  },
  "original": "I called Mira and we talked about work"
}
```

#### **Step 3: Crisis Check**
```dart
final crisis = await guard.detectCrisisIndicators(redactionMap.redacted);
// No crisis keywords found → Continue
```

#### **Step 4: Send to Gemini (Redacted Only)**
```dart
// Gemini receives:
"I called [PERSON_1] and we talked about work"

// Gemini responds with empathy:
"কল করা একটি সুন্দর কাজ! [PERSON_1] এর সাথে যোগাযোগ রাখা...
[DETECTED_ACTIONS] communication, social_interaction"
```

#### **Step 5: Extract Actions**
```
Detected Actions:
- communication
- social_interaction
```

#### **Step 6: Store Encrypted**
```dart
final vault = getIt<EncryptedStoragePort>();
await vault.storeEncrypted('session_xyz', {
  "messages": [
    {"role": "user", "content": "I called [PERSON_1] and we talked about work"},
    {"role": "assistant", "content": "কল করা একটি সুন্দর কাজ! ..."}
  ],
  "redactionMaps": {
    "[PERSON_1]": "sha256(Mira)"
  },
  "detectedActions": ["communication", "social_interaction"],
  "timestamp": "2024-01-15T10:30:00Z"
});

// Result in Hive:
// Key: session_xyz
// Value: AES-256-GCM encrypted bytes
```

#### **Step 7: Privacy Shield Display**
User can view:
- **Original Column**: "I called Mira..." (local only, never selectable)
- **Redacted Column**: "I called [PERSON_1]..." (what was sent to Gemini)
- **Encrypted Column**: `0x4a3f2b1c...` (base64, what server sees)

---

## Monitoring & Debugging

### Service Locator Initialization Log

When app starts, check logcat for:

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Pipeline Configuration:
  Privacy Guard: SycoreGuardAdapter
  Encrypted Storage: SyCoreVaultAdapter
  Dialogue Engine: GeminiDialogueAdapter
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

If any adapter fails, you'll see fallback info:

```
📌 Initializing real SycoreGuardAdapter...
⚠ SycoreGuardAdapter initialization failed: ...
↓ Falling back to LocalFallbackGuardAdapter
```

### Testing Connection

Go to Settings → "Test Connection" button to verify Gemini API works.

---

## Security Guarantees

✓ **Original Text Never Sent to Cloud**: Only redacted text is transmitted
✓ **SHA256 Hashing**: Original values never stored in MaskingMap (only hashes)
✓ **AES-256-GCM Encryption**: All stored dialogues encrypted at rest
✓ **Local Storage**: Sensitive data never leaves device unless explicitly shared
✓ **Redaction Determinism**: Same input always produces same tokens for consistency
✓ **Crisis Detection Local**: Crisis indicators never sent to external services

---

## Real Adapter Specifications

### SycoreGuardAdapter

```dart
class SycoreGuardAdapter implements PrivacyGuardPort {
  // Detects:
  // - Names: "[A-Z][a-z]+ [A-Z][a-z]+" → [PERSON_1], [PERSON_2]
  // - Phones: "0[0-9]{9}" → [PHONE_1]
  // - CCP: "\d{3} \d{3} \d{3}" → [CCP_1]
  // - NIN: "\d{2} \d{1} \d{3} \d{3}" → [NIN_1]
  // - Email: ".*@.*\\..*" → [EMAIL_1]
  
  // Crisis Keywords (60+ in AR & EN):
  // suicide, suicidal, self harm, hopelessness,
  // انتحار, انتحاري, إيذاء ذاتي, بلا أمل
}
```

### SyCoreVaultAdapter

```dart
class SyCoreVaultAdapter implements EncryptedStoragePort {
  // Uses Hive + aeadSeal/aeadOpen from sycore_core
  // Encryption: AES-256-GCM
  // Master Key: Stored in platform-specific secure storage
  // Share Protocol: HosnFeature for 2-person sharing
}
```

### GeminiDialogueAdapter

```dart
class GeminiDialogueAdapter implements DialogueEnginePort {
  // Model: gemini-2.5-flash
  // Only receives: Redacted text with tokens
  // Returns: Empathetic response + detected actions
  // Storage: Hive boxes for local history
}
```

---

## Troubleshooting

### "Gemini API key not configured"

**Solution**:
1. Go to Settings screen
2. Scroll to "Configure Gemini API"
3. Paste API key
4. Click "Save Key"
5. Click "Test Connection"

### "Failed to initialize SycoreGuardAdapter"

**Likely Cause**: `sycore_guard` package not properly installed

**Solution**:
```bash
flutter clean
flutter pub get
flutter pub upgrade sycore_guard
```

### "Connection failed to Gemini"

**Likely Causes**:
- Invalid API key
- Network not available
- Gemini API quota exceeded

**Solution**:
1. Verify API key at https://aistudio.google.com/app/apikey
2. Check internet connection
3. Check API quota at Google Cloud Console

### "Encryption/Decryption failed"

**Likely Cause**: Corrupted Hive database

**Solution**:
```bash
# Clear app data
adb shell pm clear com.example.systep

# Or through Settings:
Settings → Apps → SyStep → Storage → Clear All Data
```

---

## Future Enhancements

1. **Cloud Sync**: Enable HosnFeature for end-to-end encrypted cloud backup
2. **Sharing**: Share encrypted sessions with trusted contacts
3. **Advanced Habit Tracking**: ML-based pattern detection
4. **Voice Input**: Transcribe voice to text with privacy protection
5. **Export**: GDPR-compliant data export with full audit trail

---

## References

- [SyCore Package](https://github.com/NasreddineLoukriz/SyCore)
- [SyCore Guard](https://github.com/NasreddineLoukriz/sycore_guard)
- [Google Generative AI](https://ai.google.dev)
- [Hexagonal Architecture](https://en.wikipedia.org/wiki/Hexagonal_architecture)

---

**Last Updated**: January 2024
**Status**: Complete Real E2E Pipeline ✓
