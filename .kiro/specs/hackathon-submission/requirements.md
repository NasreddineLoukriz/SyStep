# Requirements Document

## Introduction

SyStep is a privacy-first Flutter application: an evening journal that redacts
personal data on the device before any network call, stores sessions in an
encrypted local vault, and optionally syncs ciphertext to a blind server. This
spec covers only the work required to publish SyStep for the Kiroween 2026
submission: three correctness fixes, one SDK pin, the first-run locale default,
one local-vault copy string, one display-safe encoding, and repository
publication. It deliberately excludes refactors, new features and any change to
the encryption format or the SYCORE v1 wire format.

## Glossary

- **EncryptedStoragePort**: the storage port the app reads and writes through.

- **SyCoreVaultAdapter**: the `EncryptedStoragePort` implementation backed by the

  SyCore SDK (AES-256-GCM, SYCORE wire format v1).

- **LocalFallbackVaultAdapter**: the browser/device-local encrypted store used

  when no SyCore server is configured or reachable.

- **Service Locator**: the GetIt registry in `service_locator.dart` that binds

  ports to adapters.

- **PrivacyCubit**: the cubit that loads the Privacy Shield summary state.

- **Envelope**: the SyCore v1 container; its `ciphertext` field is Base64URL

  without padding.

- **Redaction**: on-device replacement of names, numbers and identifiers with

  tokens such as `[PERSON_1]` before any network call.

- **Validation gate**: `flutter analyze --fatal-infos` followed by

  `flutter test`, run before every commit in this spec.

## Requirements

### Requirement 1: Real ciphertext bytes

**User Story:** As the Privacy Shield, I want the adapter to return the stored

ciphertext bytes, so that what I display is the record that was persisted and

not a Base64 string re-encoded as UTF-8.

#### Acceptance Criteria

1. WHEN `SyCoreVaultAdapter.getEncryptedBytes(key)` is called for an existing

   key THEN it SHALL return `sycore.unb64u(envelope.ciphertext)`.

2. The public method signature SHALL remain unchanged.

3. Storage, envelope and wire-format behaviour SHALL NOT change.

### Requirement 2: Dispose a replaced vault

**User Story:** As a user who changes the SyCore URL, I want the previous vault

released, so that the app does not keep a second live vault and its keys in

memory.

#### Acceptance Criteria

1. WHEN the service locator replaces a registered `EncryptedStoragePort` and the

   outgoing instance is a `SyCoreVaultAdapter` THEN it SHALL call `dispose()` on

   that instance before unregistering it.

2. The outgoing adapter SHALL NOT be disposed before the replacement adapter has

   been constructed successfully.

3. Adaptors other than `SyCoreVaultAdapter` SHALL be handled without a type

   assumption or a cast error.

### Requirement 3: Honest connection state

**User Story:** As a user on the local vault, I want the app to say it is local

instead of pretending to be connected, so that I can trust what the privacy

screens tell me.

#### Acceptance Criteria

1. WHEN `PrivacyCubit.loadPrivacyData()` completes and the injected storage is

   not a connected `SyCoreVaultAdapter` THEN the loaded state SHALL report

   `isServerConnected == false`.

2. WHEN the injected storage is a `SyCoreVaultAdapter` whose `isServerConnected`

   is true THEN the loaded state SHALL report `true`.

3. The honest connection check already implemented in

   `PrivacyShieldTabScreen` SHALL remain in place and unweakened.

### Requirement 4: Pinned SDK

**User Story:** As a reviewer, I want the submitted build to use one known SDK

revision, so that the code I read is the code that shipped.

#### Acceptance Criteria

1. `pubspec.yaml` SHALL pin `sycore_client` to the published tag

   `v0.1.0-alpha.3`.

2. `pubspec.lock` SHALL be committed with the resolved tag.

3. IF the tag is unavailable THEN the pin SHALL remain unchanged and the skip

   SHALL be reported.

### Requirement 5: First-run language

**User Story:** As an English-speaking judge, I want the shipped build to open in

English, so that I can evaluate the app without switching language first.

#### Acceptance Criteria

1. `SettingsRepository.defaultLanguage` SHALL be

   `String.fromEnvironment('SYSTEP_DEFAULT_LOCALE', defaultValue: 'ar')`.

2. Every released build (web, Linux, Android) SHALL be built with

   `--dart-define=SYSTEP_DEFAULT_LOCALE=en`, so a first run without a saved

   preference opens in English.

3. The test suite SHALL run with the Arabic default, so existing Arabic UI

   expectations stay valid.

4. The Arabic/English switch SHALL remain available and SHALL persist.

### Requirement 6: Honest local-vault copy

**User Story:** As a user on the local vault, I want the storage label to

describe what is actually happening, so that a local vault is not mistaken for a

failed connection.

#### Acceptance Criteria

1. WHEN the Privacy Shield renders its connection card and the active storage is

   the local vault on the web THEN it SHALL show `privacy.local`, whose English

   value is `Encrypted local vault (this browser)`.

2. WHEN the same card renders on a native platform THEN it SHALL show

   `privacy.local_native`, whose English value is

   `Encrypted local vault (this device)`.

3. This requirement changes copy and label selection only; storage selection and

   connection logic SHALL NOT change.

### Requirement 7: Display-safe session ciphertext

**User Story:** As a user opening a saved session, I want readable ciphertext

text, so that the Privacy Shield does not show mojibake.

#### Acceptance Criteria

1. WHEN the session recorder reads encrypted bytes THEN it SHALL present them as

   `base64Url.encode(bytes)`.

2. Storage, envelope and wire format SHALL NOT change.

### Requirement 8: Public repository

**User Story:** As a judge, I want the source public with visible licensing, so

that I can verify the claims in the submission.

#### Acceptance Criteria

1. The repository SHALL be initialised and published as a public GitHub

   repository under the author's account.

2. `.kiro/` SHALL be tracked, and `.kiro` SHALL NOT appear in `.gitignore`.

3. `LICENSE` SHALL exist at the repository root.

4. `.env` and every API key SHALL be absent from the working tree index and from

   all history; a search for `AIza[0-9A-Za-z_-]{10,}` across all commits SHALL

   return nothing.

5. `dist/` and `build/` SHALL stay ignored so release binaries never enter the

   index.

6. The repository description and topics SHALL be set.

### Requirement 9: Validation gate

**User Story:** As the author, I want a green gate before publishing, so that no

broken commit becomes the submission.

#### Acceptance Criteria

1. `flutter analyze --fatal-infos` SHALL exit 0 before the commit.

2. `flutter test` SHALL exit 0 before the commit.

3. IF either command fails THEN no commit, no repository creation and no push

   SHALL happen, and the failing test names SHALL be reported.
