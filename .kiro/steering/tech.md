# Tech steering

- Flutter 3.50.1, Dart 3.14. Imports use `package:material_ui/material_ui.dart`,

  the Flutter 3.50 replacement for `package:flutter/material.dart`.

- Features talk to ports only: `PrivacyGuardPort`, `DialogueEnginePort`,

  `EncryptedStoragePort`, `HabitDetectionPort`, `CrisisDetectionPort`. A screen

  never touches Hive, HTTP or the SyCore SDK directly.

- State is flutter_bloc cubits; freezed states are kept where they already exist.

- `sycore_client` is pinned to a tag `v0.1.0-alpha.3`). Wire format v1 and AAD

  values are frozen; never edit them for UI work.

- Secrets live in `.env` only, which is git-ignored. Never commit a key.

- Every change ends with `flutter analyze --fatal-infos` and `flutter test`.
