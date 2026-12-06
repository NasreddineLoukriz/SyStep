# Requirements Document

## Introduction

The Real Gentle Patterns feature lets a person review locally extracted actions
from an evening reflection, save selected actions in encrypted local storage,
and view a calm observation when three similar saved actions occur within seven
days. The feature replaces production sample pattern cards with observations
backed by the person's encrypted action records. The feature preserves the
v1.0.0 evening-reflection, privacy, storage, synchronization, and companion
behaviour outside the new action-review and pattern experience.

## Glossary

- **SyStep**: The evening-companion application.
- **Evening Reflection**: A reflection entered by a person in SyStep.
- **Action Extractor**: The local SyStep capability that identifies actions in
  an Evening Reflection.
- **Extracted Action**: An action proposed by the Action Extractor before the
  person chooses whether to save the action.
- **Accepted Action**: An Extracted Action chosen by the person for encrypted
  local storage.
- **Action Record**: The encrypted local record created from one Accepted
  Action, including the action description and the reflection timestamp.
- **Similar Actions**: Action Records whose normalized action descriptions are
  equal.
- **Pattern**: A brief, second-person observation derived from qualifying
  Similar Actions. A Pattern is not a score, streak, level, percentage, or
  target.
- **Pattern Window**: The seven-day interval ending when SyStep evaluates
  Action Records for a Pattern.
- **Hidden Pattern**: A Pattern suppressed only in the local SyStep data for
  the person who hid the Pattern.
- **v1.0.0 Behaviour**: The released evening reflection, on-device privacy
  inspection and redaction, encrypted-vault storage, optional blind-server
  synchronization, and companion-response behaviour available in v1.0.0.

## Requirements

### Requirement 1: Local action review

**User Story:** As a person reflecting in the evening, I want to review actions
identified from my reflection before saving, so that only actions I choose
become part of my local patterns.

#### Acceptance Criteria

1. WHEN a person completes an Evening Reflection, THE Action Extractor SHALL
   identify Extracted Actions on the device.

2. WHEN the Action Extractor identifies one or more Extracted Actions, THE
   SyStep SHALL present every Extracted Action for review before SyStep saves
   any corresponding Action Record.

3. WHEN a person accepts an Extracted Action during review, THE SyStep SHALL
   create one Action Record for the Accepted Action in encrypted local storage.

4. WHEN a person completes review without accepting an Extracted Action, THE
   SyStep SHALL create no Action Record for the unaccepted Extracted Action.

5. WHEN the Action Extractor identifies no Extracted Actions, THE SyStep SHALL
   complete the Evening Reflection without creating an Action Record.

### Requirement 2: Encrypted local action provenance

**User Story:** As a person using SyStep, I want every pattern to come from my
saved local actions, so that a pattern reflects actions I reviewed and accepted.

#### Acceptance Criteria

1. THE SyStep SHALL store every Action Record through EncryptedStoragePort.

2. WHEN SyStep displays a Pattern, THE SyStep SHALL associate the Pattern with
   the encrypted local Action Records that qualify the Pattern.

3. WHEN an Evening Reflection is deleted, THE SyStep SHALL remove every Action
   Record created from the deleted Evening Reflection.

4. WHEN SyStep removes an Action Record, THE SyStep SHALL reevaluate every
   Pattern associated with the removed Action Record before displaying the
   pattern list.

### Requirement 3: Repeated-action patterns

**User Story:** As a person using SyStep, I want a gentle observation only when
my own actions recur, so that a pattern is grounded in a real repeated action.

#### Acceptance Criteria

1. WHEN three or more Similar Actions have timestamps within a Pattern Window,
   THE SyStep SHALL make one Pattern for the Similar Actions available to
   display.

2. WHEN fewer than three Similar Actions have timestamps within a Pattern
   Window, THE SyStep SHALL display no Pattern for the Similar Actions.

3. WHEN SyStep evaluates a Pattern Window, THE SyStep SHALL count only Action
   Records that remain in encrypted local storage.

4. WHEN SyStep displays a Pattern, THE SyStep SHALL use a brief second-person
   observation that contains no score, streak, level, percentage, or target.

5. WHILE SyStep has no qualifying Similar Actions, THE SyStep SHALL display no
   production sample Pattern.

### Requirement 4: Local and restorable hiding

**User Story:** As a person using SyStep, I want to hide an observation and
restore it later, so that I control which patterns I see without losing my
history.

#### Acceptance Criteria

1. WHEN a person hides a Pattern, THE SyStep SHALL store the Hidden Pattern
   state in encrypted local storage.

2. WHILE a Pattern has Hidden Pattern state, THE SyStep SHALL omit the Pattern
   from the displayed pattern list.

3. WHEN a person restores a Hidden Pattern, THE SyStep SHALL remove the Hidden
   Pattern state and make the Pattern available for display when the Pattern
   still qualifies.

4. WHEN SyStep synchronizes encrypted local data through the optional
   blind-server synchronization available in v1.0.0, THE SyStep SHALL preserve
   the Hidden Pattern state as encrypted local data.

### Requirement 5: Offline availability and v1.0.0 preservation

**User Story:** As a person using SyStep without a network connection, I want
to review actions and view observations locally, so that the experience remains
available on private evenings.

#### Acceptance Criteria

1. WHILE the device has no network connection, THE SyStep SHALL identify
   Extracted Actions, present Extracted Actions for review, save Accepted
   Actions, and display qualifying Patterns.

2. THE SyStep SHALL preserve v1.0.0 Behaviour outside the Action Extractor,
   Action Record, and Pattern capabilities.

3. WHEN SyStep processes an Evening Reflection for action extraction, THE
   SyStep SHALL keep the Evening Reflection on the device for the Action
   Extractor.
