# Real Gentle Patterns Design

## Overview

Real Gentle Patterns replaces the Steps tab's in-memory sample cards with calm,
locally derived observations. After an evening reflection has completed and its
existing encrypted session is available, SyStep extracts possible actions on
the device, lets the person select the actions they want to keep, and writes
only those selections through `EncryptedStoragePort`. The existing
`HabitDetectionPort` becomes the feature boundary for this local extraction,
action-record lifecycle, pattern evaluation, and hidden-pattern lifecycle.

A qualifying group produces one brief, localized second-person observation. It
never presents the number of source actions, a score, a streak, a level, a
percentage, or a target. No production sample patterns remain in the pattern
screen.

The change leaves the v1.0.0 dialogue privacy pipeline, Privacy Shield,
encrypted session storage, optional blind-server synchronization, and
companion response behavior intact. The action extractor receives the local
reflection; it does not use `DialogueEnginePort`, HTTP, Hive, or the SyCore SDK
directly.

## Scope and Non-Goals

### In scope

- Review locally extracted actions before they are persisted.
- Persist accepted action provenance and hidden-pattern state only through
  `EncryptedStoragePort`.
- Evaluate retained local action records for repeated normalized actions in a
  seven-day window.
- Replace sample cards with observations derived from qualifying local records.
- Hide and restore observations without deleting their action history.
- Reevaluate patterns after action-record removal, including reflection
  deletion.
- Keep the flow usable when no network connection is available.

### Out of scope

- Changing SyCore wire format v1, AAD values, vault encryption, or the
  optional synchronization protocol.
- Uploading raw reflections or action records, adding a server endpoint, or
  asking the dialogue engine to extract actions.
- Reinterpreting historical unprovenanced `action_` entries as accepted action
  records. Only versioned records created by this feature qualify.
- Showing productivity metrics, qualifying counts, goals, streaks, scores, or
  progress indicators.
- Changing the existing meaning or rendering of the always-available “What was
  sent to Gemini” card.

## Architecture

```text
EveningTabScreen
  -> existing DialoguePipeline
       raw reflection -> PrivacyGuardPort -> DialogueEnginePort (redacted only)
       raw reflection + reply -> SessionRecorder -> EncryptedStoragePort
  -> ActionReviewCubit
       -> HabitDetectionPort.extractActions(local reflection)
       -> review state
       -> HabitDetectionPort.saveAcceptedActions(...)

StepsTabScreen
  -> GentlePatternsCubit
       -> HabitDetectionPort.detectGentlePatterns(...)
       -> HabitDetectionPort.hidePattern(...) / restorePattern(...)

HabitDetectionPort
  -> LocalHabitDetection
       -> EncryptedStoragePort
```

`EveningTabScreen` remains a presentation component. It asks an
`ActionReviewCubit` to begin review only after the normal dialogue pipeline
has completed an evening reflection and supplied its encrypted session ID and
creation time. It never instantiates an adapter or accesses Hive, HTTP, or the
SyCore SDK.

The existing `DialoguePipeline` continues to redact before its only dialogue
engine call, and it continues to record the session through `SessionRecorder`.
The pipeline result gains an optional non-sensitive reflection/session ID and
creation time when recording succeeds. This lets the review flow connect
accepted actions to the encrypted reflection without changing raw-text
handling or exposing the vault to the screen. If the normal session save fails,
the existing save-failure behavior remains and no review flow starts because
there is no stable reflection provenance.

`LocalHabitDetection` stays in core infrastructure and is the sole adapter
implementation of the expanded `HabitDetectionPort`. It receives
`EncryptedStoragePort` in its constructor and uses no feature imports. The
adapter contains the pure normalizer and evaluator, with an injected clock or
explicit evaluation time for deterministic tests.

## Components and Interfaces

### `HabitDetectionPort`

The existing port remains the feature-facing boundary. Its legacy methods may
remain while the implementation is migrated, but all new feature code uses the
following explicit capabilities rather than storage access:

```dart
abstract class HabitDetectionPort {
  Future<List<ExtractedAction>> extractActions({
    required String reflection,
    required DateTime reflectedAt,
  });

  Future<void> saveAcceptedActions({
    required String reflectionId,
    required DateTime reflectedAt,
    required Iterable<ExtractedAction> accepted,
  });

  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  });

  Future<void> removeActionsForReflection(String reflectionId);

  Future<void> hidePattern(String patternId);
  Future<void> restorePattern(String patternId);
  Future<Set<String>> loadHiddenPatternIds();
}
```

The action extractor is a local deterministic capability owned by
`LocalHabitDetection`. It accepts the reflection text that already remains on
the device and returns review candidates. It does not call `DialogueEnginePort`
or receive Gemini metadata as its source of truth.

`saveAcceptedActions` is idempotent for a review attempt. Each extracted action
has a stable temporary ID, and an action-record key is derived from that ID.
Retrying a partially failed confirmation rewrites the same encrypted records
rather than creating duplicates.

`detectGentlePatterns` loads only versioned, retained action records through
`EncryptedStoragePort`. It applies pure normalization and window evaluation,
then excludes hidden IDs before returning displayable patterns. It must not
return the old `Habit` statistics or any sample seed.

### `LocalHabitDetection`

`LocalHabitDetection` replaces its current exact-description grouping with:

1. Load `gentle_action_v1_` records from `EncryptedStoragePort`.
2. Decode valid records; skip malformed or unavailable values without exposing
   implementation errors to the person.
3. Normalize descriptions by trimming, collapsing internal whitespace, and
   applying locale-independent Unicode case folding.
4. Group retained records by normalized description.
5. At `evaluatedAt`, retain only group records within the immediately preceding
   seven-day pattern window.
6. Produce one pattern per group that meets the internal qualification rule.
7. Give each pattern a deterministic opaque ID derived from the normalized
   description, such as a versioned SHA-256 digest. The description never
   appears in a storage key.
8. Load encrypted hidden-state entries and filter the display projection.

The internal qualification condition is kept in the evaluator and tests. It is
not passed to a widget or localized as user-facing copy. The adapter returns
records sorted by most recent source action, while the screen may offer a calm
recency order without exposing counts.

The adapter writes and deletes only via `EncryptedStoragePort`. It does not
open Hive boxes, call the SyCore client, change AAD values, or serialize data
outside the existing encrypted storage contract.

### `ActionReviewCubit`

A new cubit in `lib/src/features/habits/logic/cubit/` owns the short action
review flow. It receives `HabitDetectionPort`, not storage or an adapter.
Freezed state follows the existing cubit convention:

```dart
@freezed
sealed class ActionReviewState with _$ActionReviewState {
  const factory ActionReviewState.idle() = _Idle;
  const factory ActionReviewState.extracting() = _Extracting;
  const factory ActionReviewState.reviewing({
    required String reflectionId,
    required DateTime reflectedAt,
    required List<ExtractedAction> actions,
  }) = _Reviewing;
  const factory ActionReviewState.saving() = _Saving;
  const factory ActionReviewState.complete() = _Complete;
  const factory ActionReviewState.error() = _Error;
}
```

`beginReview` calls the local extractor. An empty list transitions directly to
`complete` without any action-record write. `confirm(acceptedIds)` resolves the
selected candidates from the immutable review state and invokes
`saveAcceptedActions`. The cubit does not permit a second confirmation while a
save is active. The screen presents every candidate with a clear accept or
leave-unselected choice before confirmation.

### `GentlePatternsCubit`

`GentlePatternsCubit` replaces the current `HabitsCubit` sample-data path for
the Steps tab. It receives `HabitDetectionPort`, loads displayable patterns on
entry and refresh, and emits loading, loaded, and calm retryable-error states.
Its loaded state contains only eligible, non-hidden pattern view models.

`hide(patternId)` persists hidden state through the port and reloads patterns
only after the write succeeds. `restore(patternId)` removes hidden state and
reloads; a restored pattern reappears only when it still qualifies. A small
local “Hidden observations” sheet can list restorable hidden IDs using locally
resolved observation copy, separate from the displayed pattern list.

`HabitsCubit` and `HabitEntity` can be retired from this screen once all call
sites use the new cubit. The feature must not retain sample data as a fallback.

### Presentation

`EveningTabScreen` adds an `ActionReviewSheet` after a successful reflection
record. The sheet gets data and commands from `ActionReviewCubit`; it does not
perform extraction or persistence. An empty extraction result does not open a
sheet.

`StepsTabScreen` becomes a `BlocProvider`/`BlocBuilder` consumer of
`GentlePatternsCubit`. It retains the calm journal layout, refresh affordance,
and design-system components, but removes `_PatternSeed`, sample localization
lookups, count summaries, and destructive “delete pattern” behavior. Cards
show a localized brief observation and an optional hide action. They never show
counts, qualification rules, numerical achievement language, or status meters.

New copy is added to both `assets/localization/en.json` and
`assets/localization/ar.json`, then mirrored in
`lib/src/core/localization/app_localizations_data.dart`. It uses second-person,
brief, non-clinical language and contains at most one optional question. The
existing sample-pattern keys are removed or left unused only after all
production references are gone.

### Service locator and lifecycle

The service locator constructs one `LocalHabitDetection` with the currently
registered `EncryptedStoragePort` and registers it as `HabitDetectionPort`.
`ActionReviewCubit` and `GentlePatternsCubit` receive the port. When encrypted
storage is re-registered, the detection adapter and both cubits are rebuilt
with the new port, following the existing cubit replacement lifecycle. The
registration does not expose storage to a screen.

## Data Models

### `ExtractedAction`

This is an in-memory review candidate:

```dart
class ExtractedAction {
  const ExtractedAction({
    required this.id,
    required this.description,
    required this.normalizedDescription,
  });

  final String id;
  final String description;
  final String normalizedDescription;
}
```

`id` is stable for the current review attempt. The candidate is never persisted
until selected.

### `ActionRecord`

This is the encrypted provenance record written for an accepted candidate:

```dart
class ActionRecord {
  const ActionRecord({
    required this.id,
    required this.reflectionId,
    required this.description,
    required this.normalizedDescription,
    required this.reflectedAt,
  });

  final String id;
  final String reflectionId;
  final String description;
  final String normalizedDescription;
  final DateTime reflectedAt;
}
```

It is stored at `gentle_action_v1_<id>` through
`EncryptedStoragePort.storeEncrypted`. The reflected-at timestamp is the
recorded reflection time, not detection time. `reflectionId` provides the
provenance link needed to remove records when the reflection is deleted.

### `GentlePattern`

The domain result is derived rather than stored as a snapshot:

```dart
class GentlePattern {
  const GentlePattern({
    required this.id,
    required this.sourceActionRecordIds,
    required this.firstObservedAt,
    required this.lastObservedAt,
    required this.observationKey,
  });

  final String id;
  final List<String> sourceActionRecordIds;
  final DateTime firstObservedAt;
  final DateTime lastObservedAt;
  final String observationKey;
}
```

`sourceActionRecordIds` is the required local provenance association. The
presentation resolves `observationKey` to approved localized calm copy. It
need not receive a count or a storage key.

### `HiddenPatternState`

A hidden state is an encrypted entry keyed by the opaque pattern ID, for
example `gentle_pattern_hidden_v1_<digest>`, and contains the pattern ID and
hidden-at metadata. Hiding never deletes `ActionRecord` data. The state travels
through the existing encrypted-storage synchronization path as ordinary
encrypted local data, without protocol changes.

### Reflection deletion

The owner of an existing reflection-deletion command calls
`removeActionsForReflection(reflectionId)` after the reflection deletion has
been accepted. The adapter deletes every matching encrypted action record, then
the patterns cubit reloads from the remaining records before any pattern list
is shown. If the deletion path is later implemented in a different feature,
that feature calls this port method rather than inspecting action storage.

## Error Handling

- Extraction errors leave the completed reflection and existing v1.0.0 reply
  intact. The review sheet closes or displays a brief local retry state; no
  candidate is persisted.
- An empty extraction result is a successful no-op. It creates no action
  record and no sample pattern.
- Confirmation failure preserves the review selection and exposes a calm retry
  action. Idempotent record keys prevent duplicate action records if a write
  succeeded before a later write failed.
- Storage read failures or malformed encrypted values yield a safe empty or
  partial pattern list. They never create inferred patterns from missing data
  and never display adapter exception text.
- Hide and restore update the UI only after their encrypted write succeeds.
  On failure, the current list remains visible and a generic retry state is
  shown.
- Reflection deletion always triggers a fresh evaluation from retained records.
  If removal fails, the originating deletion flow reports failure and does not
  present a list that claims the action was removed.
- All local operations work with the fallback encrypted vault. A lack of
  connectivity does not block extraction, review, persistence, hiding,
  restoration, or pattern evaluation.

## Testing Strategy

Unit tests use fakes for `HabitDetectionPort` and `EncryptedStoragePort` in
`test/helpers/fakes.dart`. Widget tests cover the review sheet, empty pattern
state, no sample cards, hide/restore controls, and the absence of user-visible
counts or achievement terminology. Integration-style tests use the local
adapter and recording fakes to preserve the redaction-before-engine invariant,
local action extraction, encrypted provenance storage, reflection deletion,
and offline behavior.

Property tests cover the pure normalizer/evaluator and port orchestration.
Each property test runs at least 100 generated cases and uses this tag format:
`Feature: real-gentle-patterns, Property N: <property text>`. Tests for
localization, render composition, and existing external synchronization are
example or integration tests rather than property tests.

Existing v1.0.0 regression tests continue to cover the Privacy Shield’s
redacted handoff visibility, the dialogue pipeline’s zero-leak behavior,
encrypted session recording, optional synchronization, and companion-response
rendering. After implementation, validation runs `flutter analyze --fatal-infos`
and `flutter test`.

## Property Reflection

The review-list property and accepted/unaccepted persistence properties cover
different phases: presentation before confirmation versus the complete write
set after confirmation. They remain separate. The qualifying, nonqualifying,
and retained-only evaluation properties share a detector but cover distinct
boundaries: window qualification, below-window exclusion, and deletion/source
integrity. They remain separate.

Hide persistence and hide/restore display filtering are consolidated into one
visibility round-trip property, because successful hiding is useful only when
it changes the display projection and restoration reverses it. Reflection
removal and post-removal reevaluation are consolidated into one provenance
removal property, because a fresh result from retained records proves both
requirements. The remaining properties each validate a unique invariant.

## Correctness Properties

### Property 1: Review exposes every local extraction before persistence

For any completed reflection and any list of locally extracted actions, the
review state contains every extracted action and no action-record write occurs
before the person confirms a selection.

**Validates: Requirements 1.1, 1.2**

### Property 2: Confirmation persists exactly the accepted review subset

For any reflection ID, extracted-action list, and subset selected by the
person, confirmation writes exactly one encrypted `ActionRecord` for each
selected action and writes no record for any unselected action.

**Validates: Requirements 1.3, 1.4, 2.1**

### Property 3: Pattern provenance matches retained qualifying records

For any retained encrypted action-record collection and evaluation time, every
available pattern references exactly the retained source record IDs with its
normalized description that qualify inside the seven-day pattern window.

**Validates: Requirements 2.2, 3.1, 3.3**

### Property 4: Nonqualifying groups remain absent

For any normalized action group with too few retained records in the evaluation
window, the evaluator returns no pattern for that group.

**Validates: Requirements 3.2**

### Property 5: Removing a reflection removes its provenance and recomputes display

For any action-record collection spanning multiple reflection IDs, after one
reflection ID is removed, no record with that ID contributes to a displayed
pattern and the displayed patterns equal a fresh evaluation of the remaining
records.

**Validates: Requirements 2.3, 2.4**

### Property 6: Hidden-pattern visibility round trip preserves eligibility

For any evaluated pattern set and hidden-ID subset, hiding a qualifying pattern
persists its encrypted hidden state and excludes it from the displayed list;
restoring it makes it displayable again if and only if it still qualifies.

**Validates: Requirements 4.1, 4.2, 4.3**

### Property 7: Action-record persistence is retry-idempotent

For any reflection and accepted review subset, repeating confirmation after a
recoverable storage failure leaves at most one encrypted action record per
accepted extracted-action ID.

**Validates: Requirements 1.3, 2.1**

## Example and Integration Coverage

- Empty extraction completes without an action-record write.
  **Validates: Requirements 1.5**
- Each approved English and Arabic observation template is brief,
  second-person, non-clinical, and contains no visible score, streak, level,
  percentage, target, qualifying count, or sample wording.
  **Validates: Requirements 3.4**
- An empty detector response renders the calm empty state and no production
  sample pattern card.
  **Validates: Requirements 3.5**
- A representative encrypted-storage synchronization flow restores hidden
  state without a synchronization-protocol change.
  **Validates: Requirements 4.4**
- A no-network flow can extract, review, save, and load a qualifying pattern
  using only local fakes and the local encrypted vault.
  **Validates: Requirements 5.1**
- Focused v1.0.0 regression cases retain privacy redaction, Privacy Shield,
  encrypted session recording, optional synchronization, and companion
  behavior outside this capability.
  **Validates: Requirements 5.2**
- A recording extractor receives the on-device reflection, while the dialogue
  engine continues to receive only the existing redacted payload.
  **Validates: Requirements 5.3**
