# Implementation Plan: Real Gentle Patterns

## Overview

Implement the approved local-only action-review and gentle-pattern experience in incremental Dart/Flutter steps. Extend the existing port boundary and encrypted-storage adapter first, then connect the post-reflection review flow, replace Steps sample cards with derived observations, and cover the pure invariants with executable property tests. Preserve the v1.0.0 privacy, session-recording, encrypted-vault, synchronization, and companion-response paths outside this capability.

## Tasks

- [x] 1. Establish the versioned gentle-pattern domain contract and test support.
  - [x] 1.1 Add `ExtractedAction`, `ActionRecord`, `GentlePattern`, and hidden-pattern-state representations under `lib/src/core/domain/entities/`; expand `HabitDetectionPort` in `lib/src/core/domain/ports/habit_detection_port.dart` with extraction, accepted-action persistence, pattern detection, reflection removal, and hide/restore operations.
    - Keep all feature callers behind `HabitDetectionPort`; do not expose `EncryptedStoragePort`, Hive, HTTP, or SyCore SDK types to presentation code.
    - Retire or isolate the legacy `Habit`/`Action` API only after its remaining callers are migrated, without retaining sample-pattern fallback behavior.
    - _Requirements: 1.1, 1.3, 2.1, 2.2, 2.3, 4.1, 4.3_
  - [x]* 1.2 Add a Dart property-testing dependency compatible with Flutter 3.50.1/Dart 3.14 and extend `test/helpers/fakes.dart` with configurable `HabitDetectionPort` and encrypted-storage fakes.
    - Make generated tests executable with `flutter test`; record port calls, encrypted keys, write failures, retained values, and hidden IDs needed by the planned properties.
    - _Requirements: 1.1, 1.3, 2.1, 2.3, 4.1_

- [x] 2. Implement local extraction, encrypted provenance storage, and deterministic pattern evaluation.
  - [x] 2.1 Replace the legacy sample-oriented behavior in `lib/src/core/infrastructure/adapters/local_habit_detection.dart` with `LocalHabitDetection` support for local extraction, idempotent accepted-action writes, seven-day evaluation, removal by reflection ID, and hidden-state persistence.
    - Store accepted records only under `gentle_action_v1_` keys and hidden state only under opaque `gentle_pattern_hidden_v1_` keys through `EncryptedStoragePort`.
    - Use stable action-record IDs derived from the review candidate ID, locale-independent normalized descriptions, opaque deterministic pattern IDs, an injected clock or explicit evaluation time, retained-record filtering, and newest-source-action ordering.
    - Skip malformed or unreadable records safely. Do not change SyCore wire format v1, AAD values, vault encryption, or optional synchronization protocol.
    - _Requirements: 1.1, 1.3, 1.4, 2.1, 2.2, 2.3, 2.4, 3.1, 3.2, 3.3, 4.1, 4.4, 5.1_
  - [x]* 2.2 Write the executable property test for evaluator provenance in `test/core/infrastructure/adapters/local_habit_detection_provenance_property_test.dart`.
    - Generate at least 100 retained encrypted action-record collections and evaluation times.
    - **Property 3: Pattern provenance matches retained qualifying records.** Assert that each returned pattern references exactly the retained, same-normalized-description source IDs inside the seven-day window.
    - Tag cases `Feature: real-gentle-patterns, Property 3: Pattern provenance matches retained qualifying records`.
    - **Validates: Requirements 2.2, 3.1, 3.3**
  - [x]* 2.3 Write the executable property test for below-threshold groups in `test/core/infrastructure/adapters/local_habit_detection_nonqualifying_property_test.dart`.
    - Generate at least 100 normalized groups whose retained in-window records are below the qualification condition and assert they yield no pattern.
    - **Property 4: Nonqualifying groups remain absent.**
    - Tag cases `Feature: real-gentle-patterns, Property 4: Nonqualifying groups remain absent`.
    - **Validates: Requirements 3.2**

- [x] 3. Add post-reflection action review without changing the privacy pipeline’s external handoff.
  - [x] 3.1 Extend `lib/src/features/dialogue/logic/session_recorder.dart` and `lib/src/features/dialogue/logic/dialogue_pipeline.dart` so a successfully recorded `PipelineReply` exposes only its encrypted session ID and recorded time as optional provenance.
    - Preserve raw-text handling, redaction-before-engine ordering, rehydration, failure behavior, and the existing Privacy Shield payload. Do not add a dialogue-engine call or send an action record off-device.
    - Start no review when encrypted session recording fails.
    - _Requirements: 2.1, 5.2, 5.3_
  - [x] 3.2 Create the Freezed `ActionReviewCubit` and state files in `lib/src/features/habits/logic/cubit/`.
    - Implement idle, extracting, reviewing, saving, complete, and retryable-error states. Resolve accepted IDs from immutable review candidates, block concurrent confirmation, and transition empty extraction directly to complete without an action-record write.
    - Inject `HabitDetectionPort` only; retain selection after recoverable confirmation failure so idempotent keys make retries safe.
    - _Requirements: 1.1, 1.3, 1.4, 1.5, 2.1, 5.1_
  - [x] 3.3 Add `ActionReviewSheet` under `lib/src/features/habits/presentation/widgets/` and integrate it into `lib/src/features/dialogue/presentation/screens/evening_tab_screen.dart` after a successful recorded reflection.
    - Present every extracted action with a clear selected or unselected choice before confirmation. Do not open the sheet for an empty extraction, and use brief calm local retry copy for errors.
    - Keep `EveningTabScreen` a presentation consumer of the cubit. It must not access storage, adapters, HTTP, Hive, or SyCore SDK directly.
    - _Requirements: 1.2, 1.4, 1.5, 5.1, 5.3_
  - [x]* 3.4 Write the executable review-state property test in `test/features/habits/logic/action_review_extraction_property_test.dart`.
    - Generate at least 100 reflections and extracted-action lists. Before confirmation, assert the reviewing state contains every candidate and the fake port has no action-record write.
    - **Property 1: Review exposes every local extraction before persistence.**
    - Tag cases `Feature: real-gentle-patterns, Property 1: Review exposes every local extraction before persistence`.
    - **Validates: Requirements 1.1, 1.2**
  - [x]* 3.5 Write the executable accepted-subset property test in `test/features/habits/logic/action_review_confirmation_property_test.dart`.
    - Generate at least 100 review candidate lists and selected-ID subsets. Assert confirmation writes exactly one encrypted action record for every selected candidate and no record for an unselected candidate.
    - **Property 2: Confirmation persists exactly the accepted review subset.**
    - Tag cases `Feature: real-gentle-patterns, Property 2: Confirmation persists exactly the accepted review subset`.
    - **Validates: Requirements 1.3, 1.4, 2.1**
  - [x]* 3.6 Write the executable retry-idempotence property test in `test/features/habits/logic/action_review_idempotence_property_test.dart`.
    - Generate at least 100 accepted subsets and recoverable write-failure positions. Retry confirmation and assert that no accepted extracted-action ID has more than one `gentle_action_v1_` record.
    - **Property 7: Action-record persistence is retry-idempotent.**
    - Tag cases `Feature: real-gentle-patterns, Property 7: Action-record persistence is retry-idempotent`.
    - **Validates: Requirements 1.3, 2.1**

- [x] 4. Checkpoint - Ensure all tests pass, ask the user if questions arise.
  - Run the focused analyzer and test suite for the domain, adapter, dialogue pipeline, and action-review work completed above before beginning the pattern-screen migration.

- [x] 5. Replace sample Steps cards with displayable local gentle patterns.
  - [x] 5.1 Create `GentlePatternsCubit` and its state under `lib/src/features/habits/logic/cubit/`; update `lib/src/core/infrastructure/config/service_locator.dart` to construct `LocalHabitDetection` with `EncryptedStoragePort` and inject the port into both pattern cubits.
    - Load and refresh displayable patterns, persist hide/restore before refreshing, and keep retryable errors calm. Rebuild the adapter and cubits when encrypted storage is re-registered, following the existing replacement lifecycle.
    - Do not pass counts, storage keys, or direct storage access into cubit state or widgets.
    - _Requirements: 2.1, 3.1, 3.3, 4.1, 4.2, 4.3, 5.1_
  - [x] 5.2 Add approved English and Arabic action-review, pattern, hidden-observation, empty, and retry copy to `assets/localization/en.json` and `assets/localization/ar.json`, then add the exact generated mirror entries in `lib/src/core/localization/app_localizations_data.dart`.
    - Use brief second-person, non-clinical copy with at most one optional question. Do not add scores, streaks, levels, percentages, targets, qualification counts, sample wording, religious symbols, Halloween imagery, or third-party logos.
    - _Requirements: 3.4, 3.5_
  - [x] 5.3 Migrate `lib/src/features/habits/presentation/screens/steps_tab_screen.dart` and its pattern-card widgets to consume `GentlePatternsCubit`.
    - Remove `_PatternSeed`, sample localization lookups, legacy count/statistics summaries, and destructive pattern deletion from the production path. Render only localized observation cards for current non-hidden qualifying patterns, with refresh, hide, and a local restore affordance for hidden observations.
    - Keep source-action counts, qualification rules, status meters, and legacy sample cards out of the UI.
    - _Requirements: 3.1, 3.4, 3.5, 4.2, 4.3_
  - [x]* 5.4 Write the executable hidden-pattern visibility property test in `test/features/habits/logic/gentle_patterns_visibility_property_test.dart`.
    - Generate at least 100 eligible pattern sets and hidden-ID subsets. Assert hiding writes encrypted state and removes the matching pattern from display; after restore, it returns if and only if it still qualifies.
    - **Property 6: Hidden-pattern visibility round trip preserves eligibility.**
    - Tag cases `Feature: real-gentle-patterns, Property 6: Hidden-pattern visibility round trip preserves eligibility`.
    - **Validates: Requirements 4.1, 4.2, 4.3**

- [x] 6. Connect reflection deletion to provenance removal and fresh evaluation.
  - [x] 6.0 Add a confirmed local encrypted reflection-deletion capability.
    - Extend the encrypted session-storage deletion boundary and add the feature Cubit and presentation confirmation flow that deletes a persisted reflection/session only after the person confirms. Keep the screen limited to rendering state and dispatching Cubit commands; it must not access `EncryptedStoragePort` or any other port directly.
    - Add brief, calm localized confirmation and retry copy. Keep deletion errors visible in the originating flow, and on successful deletion supply the accepted persisted reflection ID to task 6.1 for action-provenance removal.
    - _Requirements: 2.3, 2.4_
  - [x] 6.1 Update the successful reflection-deletion flow to call `HabitDetectionPort.removeActionsForReflection(acceptedReflectionId)` after the persisted reflection/session deletion succeeds, and refresh the gentle-pattern projection only after action-provenance removal succeeds.
    - Keep action-provenance removal failure visible to its originating deletion flow. Do not inspect action-record keys or decrypt action records outside `LocalHabitDetection`.
    - _Requirements: 2.3, 2.4_
  - [x]* 6.2 Write the executable provenance-removal property test in `test/core/infrastructure/adapters/local_habit_detection_removal_property_test.dart`.
    - Generate at least 100 action-record collections spanning multiple reflection IDs. Remove one ID, then assert no remaining displayable pattern uses its records and the results equal a fresh evaluation of the remaining retained records.
    - **Property 5: Removing a reflection removes its provenance and recomputes display.**
    - Tag cases `Feature: real-gentle-patterns, Property 5: Removing a reflection removes its provenance and recomputes display`.
    - **Validates: Requirements 2.3, 2.4**

- [x] 7. Add focused widget and integration regression coverage for the approved feature boundaries.
  - [x]* 7.1 Add widget and localization tests for `ActionReviewSheet` and `StepsTabScreen` under `test/features/habits/`.
    - Cover empty extraction with no write and no sheet, review selection and retry behavior, empty pattern state, no production sample card, hide/restore controls, and English/Arabic observation copy free of visible counts and productivity terms.
    - _Requirements: 1.5, 3.4, 3.5, 4.2_
  - [x]* 7.2 Add local-adapter integration tests under `test/core/infrastructure/adapters/` for encrypted hidden-state restoration and no-network operation.
    - Verify a local-vault-only flow can extract, review, save, and display a qualifying pattern, and that representative encrypted synchronization preserves hidden state without a protocol change.
    - _Requirements: 4.4, 5.1_
  - [x]* 7.3 Extend `test/features/dialogue/dialogue_pipeline_test.dart` with v1.0.0 regression cases covering redaction-before-engine, Privacy Shield/session recording, and local action extraction input.
    - Assert the action extractor receives the local reflection while the dialogue engine receives only the existing redacted payload, and companion rendering remains unchanged outside the new review flow.
    - _Requirements: 5.2, 5.3_

- [x] 8. Final checkpoint - Ensure all tests pass, ask the user if questions arise.
  - Run `flutter analyze --fatal-infos` and `flutter test` from `/home/nasreddineloukriz/WorkFlow/products/SyStep`.
  - Resolve any regressions without changing SyCore wire format v1, AAD values, encrypted-vault behavior, optional synchronization protocol, or unrelated v1.0.0 companion behavior.

## Notes

- Tasks marked with `*` are optional test tasks and may be skipped only for a deliberately reduced MVP. The seven property tasks are specified as executable Flutter tests and should each generate at least 100 cases.
- Each implementation step uses the existing ports and Flutter BLoC/Freezed conventions. Screens never access storage, Hive, HTTP, or the SyCore SDK.
- The task plan excludes backend work, synchronization-protocol changes, raw-data uploads, productivity metrics, and sample-pattern fallbacks.
- Checkpoints require automated validation only. They do not require manual application runs or user acceptance testing.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1"] },
    { "id": 1, "tasks": ["1.2", "2.1", "3.1"] },
    { "id": 2, "tasks": ["2.2", "2.3", "3.2"] },
    { "id": 3, "tasks": ["3.3", "3.4", "3.5", "3.6"] },
    { "id": 4, "tasks": ["4"] },
    { "id": 5, "tasks": ["5.1", "5.2"] },
    { "id": 6, "tasks": ["5.3", "5.4", "6.0"] },
    { "id": 7, "tasks": ["6.1"] },
    { "id": 8, "tasks": ["6.2", "7.1", "7.2", "7.3"] },
    { "id": 9, "tasks": ["8"] }
  ]
}
```