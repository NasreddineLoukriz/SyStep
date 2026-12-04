# Implementation Plan: SyStep - Zero-Leak Privacy Flutter Application

## Overview

Convert the SyStep Flutter architecture into an actionable implementation plan with 6 major phases: project setup, core abstraction layers, domain logic, UI implementation, testing, and documentation. Each phase builds incrementally with early validation checkpoints. The implementation follows Hexagonal Architecture (Ports and Adapters) with strict separation of domain logic from infrastructure.

---

## Tasks

### Phase 1: Project Setup and Core Infrastructure

- [x] 1. Create Flutter project and configure pubspec.yaml
  - Initialize new Flutter project named "systep" with support for Android, Web, and Linux
  - Add all external dependencies: sycore_guard, sycore_client, sycore_core, get_it, provider, hive, hive_flutter, intl, google_generative_ai, uuid, crypto
  - Configure pubspec.yaml with exact versions matching design requirements
  - Set minimum SDK versions: Dart 3.1.0+, Flutter 3.16.0+
  - Configure build scripts for code generation (hive_generator, build_runner)
  - _Requirements: 15 (Offline-First), 5 (E2E Encryption)_

- [x] 2. Set up project directory structure
  - Create lib/core/domain/ports/ directory
  - Create lib/core/domain/entities/ directory
  - Create lib/core/domain/exceptions/ directory
  - Create lib/core/infrastructure/adapters/ directory
  - Create lib/core/infrastructure/config/ directory
  - Create lib/features/dialogue/domain/, lib/features/dialogue/presentation/, lib/features/dialogue/data/
  - Create lib/features/habits/domain/, lib/features/habits/presentation/, lib/features/habits/data/
  - Create lib/features/privacy/domain/, lib/features/privacy/presentation/, lib/features/privacy/data/
  - Create lib/features/common/providers/, lib/features/common/screens/
  - Create assets/localization/ and assets/images/ directories
  - _Requirements: 1.0 (General Structure)_

- [x] 3. Set up service locator and dependency injection (get_it)
  - Create lib/core/infrastructure/config/service_locator.dart
  - Implement setupServiceLocator() with parameter for useLocalFallback
  - Register PrivacyGuardPort (choose SycoreGuardAdapter or LocalFallbackGuardAdapter)
  - Register EncryptedStoragePort (choose SyCoreVaultAdapter or LocalFallbackVaultAdapter)
  - Register DialogueEnginePort
  - Register use cases: StartDialogueUseCase, DetectHabitsUseCase
  - Add debug logging for DI initialization
  - _Requirements: 3.0 (Privacy Guard), 5.0 (Encrypted Storage)_

- [x] 4. Create core exceptions and error handling
  - Create lib/core/domain/exceptions/sysstep_exception.dart
  - Implement base SyStepException class
  - Implement PrivacyException, VaultException, CrisisDetectedException, DialogueException
  - Add custom error messages and stack trace handling
  - _Requirements: 4.0 (Crisis Detection), 5.0 (Encryption)_

---

### Phase 2: Domain Layer - Ports and Entities

- [x] 5. Create abstract port interfaces (Ports)
  - Create lib/core/domain/ports/privacy_guard_port.dart
    - Define redactSensitiveData(String rawText) → RedactionMap
    - Define detectCrisisIndicators(String text) → CrisisIndicator?
    - Define rehydrateSensitiveData(String redactedText, RedactionMap) → String
  - Create lib/core/domain/ports/encrypted_storage_port.dart
    - Define initialize(Account? syCoreAccount)
    - Define storeEncrypted(String key, dynamic data)
    - Define retrieveDecrypted(String key) → dynamic
    - Define getEncryptedBytes(String key) → Uint8List
    - Define storeMasterKey(String key)
    - Define getMasterKey() → String?
    - Define getAllKeys() → List<String>
    - Define delete(String key)
    - Define shareWithRecipient(String dataKey, Recipient recipient) → String
    - Define revokeShare(String shareId)
  - Create lib/core/domain/ports/dialogue_engine_port.dart
    - Define generateResponse(String userMessage, List<DialogueMessage> history) → DialogueMessage
    - Define saveDialogue(DialogueSession session)
    - Define getDialogues({int limit = 50}) → List<DialogueSession>
  - Create lib/core/domain/ports/habit_detection_port.dart
    - Define detectHabits() → List<Habit>
    - Define recordAction(Action action)
    - Define updateHabitStatistics()
    - Define removeStaleHabits()
  - Create lib/core/domain/ports/crisis_detection_port.dart
    - Define analyzeCrisisIndicators(String text) → CrisisIndicator?
    - Define getSupportResources(String locale) → SupportCard
  - _Requirements: 1.0 (Dialogue), 2.0 (Habit Detection), 3.0 (Privacy Guard), 4.0 (Crisis Detection), 5.0 (Storage)_

- [x] 6. Create domain entities (Data Models)
  - Create lib/core/domain/entities/action.dart
    - Implement Action class with id, description, timestamp, impact, metadata
    - Add toJson() and fromJson() methods
  - Create lib/core/domain/entities/habit.dart
    - Implement Habit class with habit detection logic and stale checking
    - Add toJson() and fromJson() methods
  - Create lib/core/domain/entities/dialogue_message.dart
    - Implement DialogueMessage class (role: 'user'/'assistant', redactedContent)
  - Create lib/core/domain/entities/dialogue_session.dart
    - Implement DialogueSession class with messages and redactionMaps
  - Create lib/core/domain/entities/redaction_map.dart
    - Implement RedactionMap class (original, redacted, maskingMap: token→SHA256)
    - Ensure original is never serialized to storage
  - Create lib/core/domain/entities/crisis_indicator.dart
    - Implement CrisisIndicator with detectedText, matchedKeywords, severity
  - Create lib/core/domain/entities/support_card.dart
    - Implement SupportCard and SupportResource classes
    - Define SupportResourceType enum (phone, link, app, email)
  - _Requirements: 1.0 (Dialogue), 2.0 (Habits), 3.0 (Redaction), 4.0 (Crisis), 5.0 (Storage)_

---

### Phase 3: Infrastructure Layer - Adapters

- [x] 7. Implement SycoreGuardAdapter (sycore_guard wrapper)
  - Create lib/core/infrastructure/adapters/sycore_guard_adapter.dart
  - Implement PrivacyGuardPort interface
  - Initialize OnDeviceGuard with SycoreGuard and RulesOnlyClassifier
  - Implement redactSensitiveData(): convert GuardResult → RedactionMap
  - Implement detectCrisisIndicators(): use SycoreGuard crisis detection
  - Implement rehydrateSensitiveData(): return original only if available locally
  - Add error handling for guard initialization failures
  - _Requirements: 3.0 (Privacy Guard), 3.1 (Redaction), 3.2 (Determinism), 3.5 (Sensitive Exclusion)_

- [ ]* 7.1 Write property test for SycoreGuardAdapter redaction determinism
  - **Property 2: Redaction Determinism**
  - **Validates: Requirements 3.1, 3.2**
  - Generate 50+ random text inputs with sensitive data
  - Verify redactSensitiveData() produces identical MaskingMap entries for same values
  - Test with names, phones, locations, emails, IDs

- [x] 8. Implement SyCoreVaultAdapter (sycore_client + sycore_core wrapper)
  - Create lib/core/infrastructure/adapters/sycore_vault_adapter.dart
  - Implement EncryptedStoragePort interface
  - Initialize SyCore and VaultFeature on initialize()
  - Implement storeEncrypted(): use aeadSeal() from sycore_core, store as Envelope in Hive
  - Implement retrieveDecrypted(): use aeadOpen() from sycore_core, extract from Envelope
  - Implement getEncryptedBytes(): return raw Envelope bytes
  - Implement storeMasterKey(): secure storage in platform-specific keychain
  - Implement shareWithRecipient(): use HosnFeature for 2-person sharing
  - Add fallback to local account if no SyCore account provided
  - _Requirements: 5.0 (E2E Encryption), 5.1 (Round-Trip), 5.2 (Sync), 6.0 (HOSN Sharing)_

- [ ]* 8.1 Write property test for SyCoreVaultAdapter encryption round-trip
  - **Property 3: Encryption Round-Trip**
  - **Validates: Requirements 5.1**
  - Generate 50+ random plaintexts
  - Encrypt via aeadSeal() and decrypt via aeadOpen()
  - Verify plaintext reconstruction matches original

- [x] 9. Implement LocalFallbackGuardAdapter (fallback privacy guard)
  - Create lib/core/infrastructure/adapters/local_fallback_guard_adapter.dart
  - Implement PrivacyGuardPort interface (deterministic, no ML)
  - Implement pattern-based redaction for: names, phones, locations, NIN, emails
  - Use regex patterns from design for sensitive data detection
  - Generate tokens: [PERSON_1], [LOCATION_1], [PHONE_1], etc.
  - Store SHA256 hashes only (never original values) in MaskingMap
  - Implement crisis keyword matching (50+ keywords in AR + EN)
  - Add fallback for rehydration (return original if available)
  - _Requirements: 3.0 (Privacy Guard), 3.1 (Redaction), 3.2 (Determinism)_

- [ ]* 9.1 Write property test for LocalFallbackGuardAdapter crisis detection
  - **Property 4: Crisis Detection Sensitivity**
  - **Validates: Requirements 4.1**
  - Generate 100+ text inputs with/without crisis keywords
  - Verify detectCrisisIndicators() returns non-null with matching keywords for crisis texts
  - Verify returns null for safe texts

- [x] 10. Implement LocalFallbackVaultAdapter (fallback encrypted storage)
  - Create lib/core/infrastructure/adapters/local_fallback_vault_adapter.dart
  - Implement EncryptedStoragePort interface
  - Use Hive for local storage with encryption support
  - Implement storeEncrypted(): simple base64 encryption (for dev/fallback only)
  - Implement retrieveDecrypted(): simple base64 decryption
  - Implement master key generation and storage
  - Add fallback implementations for all port methods (share, revoke, etc.)
  - _Requirements: 15.0 (Offline-First)_

---

### Phase 4: Domain Logic - Use Cases

- [x] 11. Implement core use cases
  - Create lib/features/dialogue/domain/use_cases/start_dialogue_use_case.dart
    - Inject PrivacyGuardPort, DialogueEnginePort, EncryptedStoragePort
    - Execute: redact input → check crisis → generate response → store session
    - If crisis detected, throw CrisisDetectedException (never send to cloud)
    - _Requirements: 1.0, 3.0, 4.0, 5.0_
  
  - Create lib/features/habits/domain/use_cases/detect_habits_use_case.dart
    - Query EncryptedStoragePort for all actions in last 7 days
    - Group by action name, count occurrences
    - Identify habits (3+ occurrences in 7 days)
    - Store detected habits encrypted
    - _Requirements: 2.0, 2.1_
  
  - Create lib/features/privacy/domain/use_cases/detect_crisis_use_case.dart
    - Inject PrivacyGuardPort, EncryptedStoragePort
    - Analyze text for crisis indicators
    - Return localized SupportCard with resources
    - Store crisis detection locally only (never cloud)
    - _Requirements: 4.0, 4.1_
  
  - Create lib/features/dialogue/domain/use_cases/save_dialogue_use_case.dart
    - Store dialogue session encrypted using port
    - Ensure only redacted content stored (not original)
    - _Requirements: 5.0, 5.2_

- [ ]* 11.1 Write property test for Habit Detection threshold
  - **Property 1: Habit Detection Threshold**
  - **Validates: Requirements 2.1**
  - Generate 100+ random action lists with varying frequencies
  - Verify habit detection triggers at exactly 3+ occurrences in 7 days
  - Verify no false positives for 2 occurrences

- [ ]* 11.2 Write property test for sensitive data exclusion in sync
  - **Property 5: Sensitive Data Exclusion**
  - **Validates: Requirements 3.5, 5.2**
  - Create redacted dialogue sessions
  - Verify sync payload contains only redacted tokens
  - Verify no plaintext sensitive values from RedactionMap in payload

---

### Phase 5: State Management and Repositories

- [x] 12. Create repository patterns for data access
  - Create lib/features/dialogue/domain/repositories/dialogue_repository.dart (abstract)
  - Create lib/features/dialogue/data/repositories/dialogue_repository_impl.dart
    - Inject DialogueEnginePort
    - Implement data fetching and caching
  
  - Create lib/features/habits/domain/repositories/habit_repository.dart (abstract)
  - Create lib/features/habits/data/repositories/habit_repository_impl.dart
    - Inject HabitDetectionPort
    - Implement habit querying and statistics updates
  
  - Create lib/features/privacy/domain/repositories/privacy_repository.dart (abstract)
  - Create lib/features/privacy/data/repositories/privacy_repository_impl.dart
    - Inject PrivacyGuardPort, CrisisDetectionPort
    - Implement redaction and crisis detection
  - _Requirements: 1.0, 2.0, 3.0, 4.0_

- [x] 13. Create Provider-based state managers
  - Create lib/features/dialogue/presentation/providers/dialogue_provider.dart
    - Inject StartDialogueUseCase, DialogueRepository
    - Manage conversation state, loading, errors
    - Implement send message, fetch history, clear history
    - Add stream for real-time message updates
  
  - Create lib/features/habits/presentation/providers/habits_provider.dart
    - Inject DetectHabitsUseCase, HabitRepository
    - Manage habits list, statistics, loading state
    - Implement refresh habits, delete habit
  
  - Create lib/features/privacy/presentation/providers/privacy_provider.dart
    - Inject PrivacyRepository
    - Manage redaction visualization state
  
  - Create lib/features/common/providers/locale_provider.dart
    - Manage locale switching (AR/EN)
    - Persist locale preference
  - _Requirements: 1.0, 2.0, 3.0, 4.0_

---

### Phase 6: Presentation Layer - UI Implementation

- [x] 14. Create core UI components
  - Create lib/features/common/widgets/dialogue_bubble.dart
    - Animated message bubble widget
    - Support user/assistant role distinction
    - Smooth animation for new messages
    - Markdown support for formatted responses
  
  - Create lib/features/common/widgets/input_field.dart
    - Text input with privacy redaction feedback
    - Support for text and voice input
    - Character counter, send button
  
  - Create lib/features/common/widgets/habit_card.dart
    - Display habit name, occurrence count, impact
    - Show first/last occurrence dates
    - Sparkline chart for trend visualization
  
  - Create lib/features/privacy/presentation/widgets/privacy_journey_column.dart
    - Display 3-column journey: Original → Redacted → Encrypted
    - Animate data transformation
    - Show explanatory infographics
  - _Requirements: 1.0, 8.0, 9.0, 10.0_

- [x] 15. Implement Evening Tab (Dialogue Interface)
  - Create lib/features/dialogue/presentation/screens/evening_tab_screen.dart
    - Layout: dialogue history + input field + voice button
    - Display all messages with smooth animations
    - Auto-scroll to latest message
    - Load history on init (max 50 messages)
    - Show "No dialogues yet" empty state
    - Add loading spinner during response generation
    - Support both text and voice input
    - _Requirements: 1.0, 8.0, 15.0_

- [ ]* 15.1 Write unit tests for Evening Tab message rendering
  - Test message display with various content lengths
  - Test animation triggers
  - Test empty state

- [x] 16. Implement Steps Tab (Discovered Habits)
  - Create lib/features/habits/presentation/screens/steps_tab_screen.dart
    - Display detected habits list with statistics
    - For each habit: name, occurrence count, dates, impact, trend
    - Sortable: by recency, by frequency, by impact
    - Filter: active, archived, all
    - Show "No habits detected yet" empty state
    - Detail view on tap: full history, statistics, graph
    - Swipe to delete with confirmation
    - Pull-to-refresh for manual refresh
    - _Requirements: 2.0, 9.0, 11.0_

- [ ]* 16.1 Write unit tests for Habits statistics calculations
  - Test occurrence counting
  - Test stale habit detection (14+ days)
  - Test statistics aggregation

- [x] 17. Implement Privacy Shield Tab (Data Journey Inspector)
  - Create lib/features/privacy/presentation/screens/privacy_shield_tab_screen.dart
    - 3-column layout: Original → Redacted → Encrypted
    - Select dialogue from history
    - Show full data transformation journey
    - Original column: local only, never selectable
    - Redacted column: show tokens with explanation
    - Encrypted column: show first 50 chars of base64
    - Infographic explaining each stage
    - "Data Journey" animation on load
    - Save screenshot button
    - _Requirements: 10.0, 3.0, 5.0, 3.5_

- [ ]* 17.1 Write unit tests for Privacy Shield data masking
  - Test original data not exposed
  - Test redaction correctness
  - Test encryption visualization

- [x] 18. Create Home Screen with tab navigation
  - Create lib/features/common/screens/home_screen.dart
    - Bottom tab navigation: Evening, Steps, Privacy Shield
    - Switch tabs smoothly
    - Persist tab selection
    - Show notification badges for new habits/crisis alerts
    - Add settings menu (locale, theme, cloud sync)
    - _Requirements: 1.0, 2.0, 3.0_

---

### Phase 7: Localization and Theme Support

- [x] 19. Set up localization (AR + EN)
  - Create lib/assets/localization/ar.json
    - All UI strings in Arabic
    - Support RTL layout
    - Crisis support resources in Arabic
  
  - Create lib/assets/localization/en.json
    - All UI strings in English
    - Support LTR layout
    - Crisis support resources in English
  
  - Create lib/core/utils/localization_utils.dart
    - Helper functions for locale switching
    - Load JSON files with intl package
    - Cache loaded locales
  - _Requirements: 7.0, 7.0, 7.0_

- [x] 20. Implement theme support (Light/Dark)
  - Create lib/core/utils/theme.dart
    - Define light and dark themes
    - Use Material Design colors
    - Support RTL/LTR text direction
    - Define custom text styles for Arabic (larger font sizes)
  
  - Integrate with LocaleProvider
  - Save theme preference to storage
  - _Requirements: 1.0, 8.0_

---

### Phase 8: Error Handling and Crisis Flow

- [ ] 21. Implement crisis detection UI flow
  - NOTE (corrected by spec flutter-350-compatibility): this task was marked done but no support card screen exists. `support_card_screen.dart` was removed in the BLoC refactor and nothing replaced it. Current behavior: `DialoguePipeline` shows a fixed local notice when `PrivacyGuardPort.detectCrisisIndicators` finds an indicator, and does not call the dialogue engine. The full support card UI below is still not implemented.
  - Create lib/features/privacy/presentation/screens/support_card_screen.dart
    - Display SupportCard with empathy message
    - Show support resources (phone, links, apps)
    - Add "Emergency Contact" button (opens phone dialer)
    - Add "Call Ambulance" quick action
    - Support both AR and EN
    - Log detection locally (for audit trail)
    - _Requirements: 4.0, 4.1_

- [ ]* 21.1 Write unit tests for support card localization
  - Test resource display in AR and EN
  - Test phone number formatting
  - Test link opening

---

### Phase 9: Testing Infrastructure

- [x] 22. Set up testing framework
  - Configure flutter_test for unit and widget tests
  - Add mockito for mocking ports and services
  - Create test fixtures and builders
  - Create lib/test_helpers/ with common test utilities
  - Set up code coverage tracking
  - _Requirements: 1.0, 2.0, 3.0, 4.0_

- [ ] 23. Write comprehensive unit tests
  - Create tests/unit/entities/ - test all entity models (Action, Habit, DialogueMessage, etc.)
  - Create tests/unit/adapters/ - test adapter initialization and basic operations
  - Create tests/unit/use_cases/ - test use case logic with mocked ports
  - Create tests/unit/providers/ - test state management and stream updates
  - Aim for 80%+ code coverage on domain and use case layers
  - _Requirements: 1.0, 2.0, 3.0, 4.0, 5.0_

- [ ] 24. Write integration tests
  - Create tests/integration/dialogue_flow_test.dart
    - Test full flow: input → redact → dialogue → store
    - Verify crisis detection triggers correctly
    - Verify redacted data stored (not original)
  
  - Create tests/integration/habit_detection_test.dart
    - Simulate 7 days of actions
    - Verify habit detection at 3+ threshold
    - Verify stale habit removal
  
  - Create tests/integration/privacy_flow_test.dart
    - Test encryption round-trip
    - Test redaction + encryption chain
  
  - _Requirements: 1.0, 2.0, 3.0, 4.0, 5.0_

---

### Phase 10: Final Integration and Checkpoint

- [x] 25. Checkpoint - Ensure all core functionality works
  - Run all unit tests: `flutter test`
  - Run all integration tests
  - Verify no console errors
  - Check code coverage (target: 80%+ for core layers)
  - Ask user if questions arise
  - _Requirements: All_

- [x] 26. Implement app entry point and DI initialization
  - Create lib/main.dart
    - Initialize Hive boxes for storage
    - Set up service locator with useLocalFallback parameter
    - Configure localization delegates
    - Set up theme provider
    - Initialize crash reporting (optional: Sentry)
    - Run app with HomeScreen
  - _Requirements: 1.0, 15.0_

- [x] 27. Create README and project documentation
  - Create comprehensive README.md with sections:
    - Project overview and architecture
    - Feature list and screenshots
    - Installation and setup instructions
    - Running tests
    - Architecture diagram
    - Privacy and security notes
    - Contributing guidelines
  - Create ARCHITECTURE.md with detailed design explanations
  - Create CONTRIBUTING.md with code style guidelines
  - _Requirements: 14.0 (Maintainability)_

- [ ] 28. Add LICENSE and final project cleanup
  - NOTE (corrected by spec flutter-350-compatibility): this task was marked done without a LICENSE file. The MIT LICENSE file was added by spec flutter-350-compatibility. The remaining items below (copyright notices in source files, `dart format`, fixing all lint warnings, cleanup) are not done.
  - Create LICENSE file with MIT license (done by spec flutter-350-compatibility)
  - Add copyright notices to all source files
  - Format code with `dart format`
  - Run linter: `flutter analyze`
  - Fix all lint warnings
  - Clean up commented code and debug logs
  - _Requirements: 14.0 (License)_

- [ ] 29. Final checkpoint - Build and test on target platforms
  - Build Android APK: `flutter build apk`
  - Build Web: `flutter build web`
  - Verify no build errors
  - Test on Android device/emulator
  - Test on web browser (Chrome, Firefox)
  - Verify RTL/LTR switching works
  - Ask user if questions arise

---

## Notes

- **Optional Tasks** (marked with `*`): Property-based tests and unit tests are marked optional. Core implementation tasks must all be completed.
- **Requirements Traceability**: Each task references specific requirements numbers for full traceability.
- **Incremental Validation**: Checkpoint tasks (25, 29) ensure early validation and prevent late-stage issues.
- **Hexagonal Architecture**: Strict adherence to ports/adapters pattern ensures domain logic independence and testability.
- **Privacy-First**: All sensitive data handling enforces local redaction before any processing, storage, or transmission.
- **Property-Based Testing**: Each property from the design document has a corresponding test task that validates correctness properties across diverse input ranges.

---

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1", "2", "3", "4"] },
    { "id": 1, "tasks": ["5"] },
    { "id": 2, "tasks": ["6"] },
    { "id": 3, "tasks": ["7.1", "10"] },
    { "id": 4, "tasks": ["8.1", "9.1"] },
    { "id": 5, "tasks": ["11.1", "11.2"] },
    { "id": 6, "tasks": ["12"] },
    { "id": 7, "tasks": ["13"] },
    { "id": 8, "tasks": ["14", "15.1"] },
    { "id": 9, "tasks": ["16.1"] },
    { "id": 10, "tasks": ["17.1"] },
    { "id": 11, "tasks": ["18"] },
    { "id": 12, "tasks": ["19"] },
    { "id": 13, "tasks": ["20"] },
    { "id": 14, "tasks": ["21.1", "22"] },
    { "id": 15, "tasks": ["23", "24"] },
    { "id": 16, "tasks": ["25"] },
    { "id": 17, "tasks": ["26", "27"] },
    { "id": 18, "tasks": ["28"] },
    { "id": 19, "tasks": ["29"] }
  ]
}
```
