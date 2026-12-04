# SyStep Hackathon Submission Design

## Overview

This submission-preparation change is intentionally surgical. It corrects the
ciphertext-byte conversion, vault replacement lifecycle, and displayed
connection state; pins the SDK when its requested tag is available; sets the
first-run locale; updates local-vault copy; and prepares repository metadata
for publication. It does not change the envelope, storage, public API, or wire
format.

## Scope

The change is limited to the existing adapter, service locator, privacy state
and copy, locale default, SDK dependency, and repository publication checks.
No refactor or new storage behavior is included.

## Architecture

The app accesses encrypted storage through `EncryptedStoragePort`. The service
locator binds that port either to `SyCoreVaultAdapter`, which uses the SyCore
SDK, or to an existing local fallback. `PrivacyCubit` receives the port and
uses it to populate the Privacy Shield state. The Privacy Shield selects copy
from the active storage path and platform.

The SyCore adapter reads ciphertext from the SyCore envelope. The envelope
stores ciphertext as Base64URL text, while the adapter interface returns raw
bytes. Session display code encodes any stored ciphertext bytes as Base64URL
text before presentation.

## Components and Interfaces

### `SyCoreVaultAdapter`

`SyCoreVaultAdapter.getEncryptedBytes(key)` keeps its public signature and
decodes `envelope.ciphertext` with the SDK helper before returning bytes. The
adapter exposes the existing `isServerConnected` property and `dispose()` for
its lifecycle.

### Service locator

The service locator owns `EncryptedStoragePort` registrations. It constructs a
replacement before changing the registration. Before unregistering an existing
port, it checks whether that instance is a `SyCoreVaultAdapter`; if so, it
awaits `dispose()`. Other storage implementations retain their existing
lifecycle behavior.

### `PrivacyCubit` and Privacy Shield

`PrivacyCubit` receives an `EncryptedStoragePort`. It reports a server
connection only when the injected port is a `SyCoreVaultAdapter` whose
`isServerConnected` property is true. The Privacy Shield retains its existing
connection check and selects local-vault copy from the active storage path and
platform. Local copy states that the vault is encrypted without presenting it
as a failed SyCore connection.

### Settings and dependency configuration

`SettingsRepository.defaultLanguage` supplies the first-run locale while saved
preferences continue to take precedence. The dependency configuration updates
`sycore_client.ref` only after its requested Git tag has been verified, then
regenerates `pubspec.lock` with `flutter pub get`.

### Repository publication

Git initialization occurs only after `.gitignore`, `.env.example`, `.kiro/`,
and `LICENSE` are verified. A staged-file review and secret scan occur before
the initial commit and GitHub publication.

## Data Models

No persisted data model changes are introduced.

The SyCore envelope continues to store `ciphertext` as Base64URL text. Storage
and callers of `getEncryptedBytes` continue to use ciphertext bytes. Privacy
state continues to carry an `isServerConnected` value, derived from the active
storage implementation. Saved language preferences retain their existing
format and precedence.

## Correctness Properties

- `getEncryptedBytes` returns decoded ciphertext bytes, rather than UTF-8 bytes
  for the Base64URL text.
- Replacing a vault never disposes the outgoing SyCore adapter before a
  replacement has been constructed successfully.
- Only a connected `SyCoreVaultAdapter` produces
  `isServerConnected == true`; a local fallback produces `false`.
- Existing saved language preferences override the first-run default.
- Local-vault wording describes encrypted local storage and does not imply a
  failed server connection.
- The envelope, storage behavior, public APIs, and SYCORE wire format remain
  unchanged.

## Error Handling

If the requested SDK tag is unavailable, the dependency pin remains unchanged
and the skip is reported. If replacement adapter construction fails, the
existing registration remains intact and is not disposed. Non-SyCore storage
implementations are handled without a type cast or disposal assumption.

If either validation command fails, publication stops: no commit, repository
creation, or push occurs, and the failing test names are reported. A failed
secret scan or staged-file review also blocks the initial commit and
publication.

## Testing Strategy

Focused regression tests cover decoded ciphertext bytes, disposal of a replaced
SyCore vault, honest connection state, first-run language behavior, and
local-vault copy where practical.

The validation gate runs `flutter analyze --fatal-infos` followed by `flutter
test` after code changes and immediately before the commit. Dependency work
verifies the requested tag before editing `pubspec.yaml` and runs `flutter pub
get` only after a valid pin is selected. Publication checks verify that staged
files exclude `.env`, include `.kiro/` and `LICENSE`, contain no Gemini-style
key pattern, and that the created GitHub repository is public.
