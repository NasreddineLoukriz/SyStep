# Implementation Plan: Hackathon Submission

## Overview

Address the requested SyCore vault, service-locator, privacy-state, dependency, localization, copy, and repository-publication work. Inspect the current state first, implement the independent fixes, add focused regression coverage, then validate and publish only if every required check succeeds.

---

## Tasks

- [ ] 1. Inspect the requested adapter, service locator, privacy cubit, locale, copy, and repository state.
  - Verify current ciphertext conversion, storage replacement behavior, connection status, default language, local-vault copy, `.gitignore`, `.kiro/`, and `LICENSE`.
  - Check whether `v0.1.0-alpha.2` is published before changing the SDK ref.

- [ ] 2. Fix ciphertext bytes in `lib/src/core/infrastructure/adapters/sycore_vault_adapter.dart`.
  - Decode `envelope.ciphertext` with `sycore.unb64u`.
  - Keep the existing method signature.

- [ ] 3. Dispose replaced SyCore vault adapters in `lib/src/core/infrastructure/config/service_locator.dart`.
  - Dispose an existing `SyCoreVaultAdapter` before unregistering `EncryptedStoragePort`.

- [ ] 4. Make `PrivacyCubit` report an honest storage connection state.
  - Derive the state from the injected storage type and `isServerConnected`.

- [ ] 5. Pin `sycore_client` if `v0.1.0-alpha.2` is published.
  - Update `pubspec.yaml` and `pubspec.lock` only when the tag exists.
  - Run `flutter pub get` after the change.

- [ ] 6. Set English as the first-run language and update local-vault copy.
  - Preserve stored language choices and the language switch.
  - Update only user-facing local-vault wording.

- [ ] 7. Add focused regression tests for the requested behavior.
  - Cover decoded ciphertext bytes, vault disposal, honest connection state, first-run English, and local-vault copy where practical.

- [ ] 8. Validate and publish.
  - Run `flutter analyze --fatal-infos` and `flutter test`.
  - Initialize Git, verify staged files, commit, create the public GitHub repository, push, add description/topics, and verify tracking/security requirements.

## Notes

- Do not add `.env` to the repository or `.kiro` to `.gitignore`.
- Do not introduce Halloween/spooky content.
- Stop and report if validation, tag discovery, GitHub publication, or secret scanning fails.

---

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1"] },
    { "id": 1, "tasks": ["2", "3", "4", "5", "6"] },
    { "id": 2, "tasks": ["7"] },
    { "id": 3, "tasks": ["8"] }
  ]
}
```
