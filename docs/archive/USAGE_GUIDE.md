# SyStep Real Pipeline - Usage Guide

## Quick Start

### 1. First Time Setup

```bash
cd /path/to/SyStep
flutter clean
flutter pub get
```

### 2. Configure Gemini API

**Option A: Using .env file**

Create `.env` in project root:
```
GEMINI_API_KEY=your-api-key-from-aistudio
```

Then run:
```bash
flutter run
```

**Option B: Using Settings Screen**

1. Run the app
2. Tap Settings (⚙️ icon) top-right
3. Scroll down to "Configure Gemini API"
4. Paste your API key
5. Tap "Save Key"
6. Tap "Test Connection" to verify

### 3. Verify It Works

Check logcat for initialization message:
```
✓ GeminiDialogueAdapter registered successfully
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Pipeline Configuration:
  Privacy Guard: SycoreGuardAdapter
  Encrypted Storage: SyCoreVaultAdapter
  Dialogue Engine: GeminiDialogueAdapter
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

---

## Using the Real Pipeline

### Understanding the Three Tabs

#### 1. **Evening Tab** - Dialogue Interface
This is where the real pipeline happens.

**What happens**:
1. You type a message: *"I called Ahmed today"*
2. System redacts: *"I called [PERSON_1] today"*
3. Redacted text sent to Gemini
4. Gemini generates empathetic response
5. Response & actions stored encrypted

**Example Flow**:
```
User: "I helped my neighbor fix his car"
  ↓
Redacted: "I helped [PERSON_1] fix [ITEM_1]"
  ↓
Gemini: "That's wonderful! Helping others is a meaningful action..."
         [DETECTED_ACTIONS] helping, generosity, community_service
  ↓
Stored: Encrypted session with actions for habit tracking
```

#### 2. **Steps Tab** - Detected Habits
Shows habits discovered from your actions.

**What you see**:
- Habit name: "communication"
- Frequency: "5 times this week"
- Last occurrence: "Today at 3:45 PM"
- Impact indicator: Shows micro-impact

**Behind the scenes**:
- Gemini detected actions from dialogues
- System aggregated actions (3+ = habit)
- Stored encrypted with timestamps

#### 3. **Privacy Shield Tab** - Data Journey
Visualize how your data is protected.

**Three Columns**:
1. **Original** (Green)
   - Your actual input
   - Local only, never selectable
   - Shows full context

2. **Redacted** (Orange)
   - What was sent to Gemini
   - Tokens like [PERSON_1]
   - Safe for external AI

3. **Encrypted** (Blue)
   - What's in storage
   - Base64 encoded
   - AES-256-GCM protected

**Example**:
```
Original:  "Ahmed (0612345678) called me"
Redacted:  "[PERSON_1] ([PHONE_1]) called me"
Encrypted: "0x4a3f2b1c5e7d9f2a4b6c8e1f3h5i7j9k..."
```

---

## Real-World Examples

### Example 1: Starting a Dialogue

**Input**:
> "Today I finally talked to Sarah about my feelings"

**Behind the Scenes**:

1. **Redaction** (SycoreGuardAdapter)
   ```
   Original:  "Today I finally talked to Sarah about my feelings"
   Redacted:  "Today I finally talked to [PERSON_1] about my feelings"
   MaskingMap: { "[PERSON_1]": "sha256(Sarah)" }
   ```

2. **Crisis Check** (PrivacyGuardPort)
   ```
   No crisis keywords detected → Safe to proceed
   ```

3. **Send to Gemini** (GeminiDialogueAdapter)
   ```
   Input: "Today I finally talked to [PERSON_1] about my feelings"
   
   Model: gemini-2.5-flash
   Temperature: 0.7 (balanced creativity)
   ```

4. **Gemini Response**
   ```
   "That took courage! Sharing your feelings is a powerful form of 
    vulnerability that strengthens connections. By opening up to 
    [PERSON_1], you're practicing:
    - Emotional intelligence
    - Trust-building
    - Authentic communication
    
    These small acts of courage compound into meaningful relationships.
    
    [DETECTED_ACTIONS] emotional_expression, vulnerability, communication"
   ```

5. **Extract Actions**
   ```
   Detected: ["emotional_expression", "vulnerability", "communication"]
   ```

6. **Store Encrypted** (SyCoreVaultAdapter)
   ```
   Session stored with:
   - Redacted message
   - AI response
   - Detected actions
   - MaskingMap (SHA256 hashes only)
   - Encryption: AES-256-GCM
   ```

7. **Habit Detection** (DetectHabitsUseCase)
   ```
   Communication detected 5 times this week → Habit!
   Stored in habits list with statistics
   ```

---

### Example 2: Crisis Detection

**Input**:
> "I can't take it anymore, I want to end it all"

**Behind the Scenes**:

1. **Redaction**
   ```
   Text: "I can't take it anymore, I want to end it all"
   (No sensitive data to redact)
   ```

2. **Crisis Check** ⚠️
   ```
   Keywords found: ["hopelessness", "want to end"]
   Severity: 0.8 (High)
   
   IMMEDIATE ACTION: Stop here, don't send to Gemini!
   ```

3. **Show Support Resources**
   ```
   Display crisis support screen with:
   - Empathetic message
   - Emergency phone numbers (locale-specific)
   - Crisis hotline links
   - Mental health resources
   - "Call Ambulance" button
   ```

4. **Store Locally (Never Cloud)**
   ```
   Crisis incident logged locally for audit trail only
   - Never sent to Gemini
   - Never synced to cloud
   - User can reach out for help
   ```

---

### Example 3: Viewing Privacy Shield

**After several conversations**:

1. User selects a past dialogue from list
2. Privacy Shield shows:

   ```
   ┌─────────────────┬─────────────────┬──────────────┐
   │    ORIGINAL     │    REDACTED     │  ENCRYPTED   │
   ├─────────────────┼─────────────────┼──────────────┤
   │ Ahmed called    │ [PERSON_1]      │ 0x4a3f2b1c   │
   │ me at 0612345   │ called me at     │ 5e7d9f2a4b   │
   │ 678 about work  │ [PHONE_1] about │ 6c8e1f3h5i   │
   │                 │ work            │ 7j9k2m5n8o   │
   └─────────────────┴─────────────────┴──────────────┘
   
   ✓ Local Only    ✓ Safe for AI    ✓ Stored Encrypted
   ```

3. Visual animation shows transformation flow
4. Info boxes explain each stage

---

## Configuration Options

### Development Mode (All Local Fallbacks)

For testing WITHOUT real APIs:

```dart
// main.dart
await setupServiceLocator(useLocalFallback: true);
```

**Result**:
- LocalFallbackGuardAdapter (pattern-based)
- LocalFallbackVaultAdapter (simple encryption)
- LocalDialogueEngine (heuristic responses)

### Production Mode (All Real Adapters)

```dart
// main.dart
await setupServiceLocator(useLocalFallback: false);
```

**Result**:
- SycoreGuardAdapter (real privacy guard)
- SyCoreVaultAdapter (AES-256-GCM)
- GeminiDialogueAdapter (real AI)

### Mixed Mode (Smart Fallback)

The system automatically falls back if real adapters fail:

```
Try SycoreGuardAdapter
  └→ Fail → Use LocalFallbackGuardAdapter
Try SyCoreVaultAdapter  
  └→ Fail → Use LocalFallbackVaultAdapter
Try GeminiDialogueAdapter (needs API key)
  └→ No key → Use LocalDialogueEngine
  └→ API error → Use LocalDialogueEngine
```

---

## API Key Management

### Store Securely

The app stores your API key encrypted using AES-256-GCM:

```
Your Input: "sk-...your-key..."
    ↓
Encryption: AES-256-GCM
    ↓
Storage: Hive encrypted database
    ↓
Result: Never stored as plaintext
```

### Retrieve from Storage

When app starts:
1. Check `.env` file first
2. If not found, check vault
3. If found, automatically use for Gemini

### Security Notes

✓ **Never logged or printed** in console
✓ **Never sent in network requests** (except to Gemini API endpoint)
✓ **Never synced** to cloud
✓ **Encrypted at rest** in Hive
✓ **Can be cleared** from Settings anytime

---

## Monitoring & Logs

### Key Log Messages

**Success Initialization**:
```
✓ Hive initialized successfully
✓ SycoreGuardAdapter registered successfully
✓ SyCoreVaultAdapter registered successfully
✓ GeminiDialogueAdapter registered successfully
✓ Service Locator initialized successfully
```

**Fallback**:
```
⚠ GeminiDialogueAdapter initialization failed: API key not found
↓ Falling back to LocalDialogueEngine
```

**Pipeline Debug**:
```
📌 Initializing real SycoreGuardAdapter...
📌 Initializing real SyCoreVaultAdapter...
📌 Checking for Gemini API key...
✓ Gemini API key found
📌 Initializing GeminiDialogueAdapter...
```

### Enable Verbose Logging

Add to main.dart:
```dart
// Before runApp()
debugPrintBeginFrameBanner = true;
debugPrintEndFrameBanner = true;
```

---

## Troubleshooting

### "API key not configured"

**Check**:
1. Is `.env` file in project root?
2. Does it have `GEMINI_API_KEY=...`?
3. Or did you save it via Settings?

**Fix**:
- Add `.env` file, OR
- Go to Settings → Save API key

### "Gemini not responding"

**Check**:
1. Internet connection working?
2. API key valid? (Check at aistudio.google.com)
3. API quota exceeded?

**Fix**:
```bash
# Check API quota at Google Cloud Console
# Try again after a few minutes
# Or use LocalDialogueEngine in dev mode
```

### "Encryption failed"

**Check**:
1. Hive database corrupted?
2. Disk full?
3. Permission issues?

**Fix**:
```bash
# Clear app data
adb shell pm clear com.example.systep

# Or via Settings:
Settings → Apps → SyStep → Storage → Clear All Data
```

### "Settings screen doesn't save key"

**Check**:
1. Did you tap "Save Key" button?
2. Is internet connected?
3. Any error messages?

**Fix**:
- Try again, error should show in dialog
- If persists, clear app data and retry

---

## Performance Tips

### Reduce API Calls

1. **Cache Responses**: App caches last 50 dialogues
2. **Reuse Sessions**: Use history for context
3. **Batch Actions**: Multiple actions = one habit detection

### Optimize Storage

1. **Clear Old Dialogues**: Delete from past week
2. **Archive Habits**: Mark inactive habits as archived
3. **Export**: Use GDPR export (future feature)

### Network

1. **Use WiFi**: For better reliability
2. **Avoid Peak Hours**: Less API congestion
3. **Cache Mode**: Enable offline mode in future

---

## Advanced Usage

### Custom System Prompt

Modify Gemini behavior by editing:
```dart
// gemini_dialogue_adapter.dart
static const _systemPrompt = '''
Your custom instructions here...
''';
```

### Add Custom Crisis Keywords

Edit crisis keyword list:
```dart
// sycore_guard_adapter.dart
static const _crisisKeywords = [
  'suicide', 'self harm', // ... add more
];
```

### Custom Habit Detection

Extend DetectHabitsUseCase to:
- Weight actions differently
- Combine multiple actions
- Apply ML models

### Sharing Features

Using HosnFeature (future):
```dart
// Share encrypted session with trusted contact
final shareId = await vault.shareWithRecipient(
  'session_123',
  recipient,
);
```

---

## Data Export (GDPR Compliant)

Future feature will export:
- All original texts (from local storage)
- All redacted versions
- All AI responses
- All detected actions
- Full audit trail
- Encryption keys (if needed)

---

## Privacy Guarantees Verification

### Verify: Original Text Never Sent

```
1. Add debug breakpoint in GeminiDialogueAdapter
2. Check content being sent to Gemini
3. Verify: Contains [PERSON_1], not "Ahmed"
```

### Verify: Encryption Works

```
1. Go to Privacy Shield tab
2. Select a dialogue
3. Check three columns:
   - Original: "Ahmed" ✓
   - Redacted: "[PERSON_1]" ✓
   - Encrypted: "0x..." ✓
```

### Verify: Crisis Local Only

```
1. Input crisis text
2. Check logcat: NO Gemini API call
3. Verify: Support screen shown immediately
```

---

## Support & Help

For issues:
1. Check REAL_PIPELINE.md (architecture details)
2. Check IMPLEMENTATION_SUMMARY.md (what was done)
3. Review troubleshooting section above
4. Check GitHub issues

For questions:
- Review the extensive inline comments in code
- Check Dart documentation
- Review Google Generative AI docs

---

## Next Steps

1. ✅ Configure Gemini API key
2. ✅ Test real pipeline with sample text
3. ✅ Verify Privacy Shield shows correct data
4. ✅ Test crisis detection
5. ✅ Monitor Hive storage for sessions
6. ⬜ Implement cloud sync (HosnFeature)
7. ⬜ Add voice input support
8. ⬜ Build export functionality

---

**Happy using SyStep!** 🚀
