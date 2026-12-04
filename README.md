# SyStep

**Not a productivity score. A gentler memory of your day.**

SyStep is an evening companion for people who finish the day thinking, *"I did nothing today."* It creates a quiet place to notice small acts of care, patience, connection and self-respect that would otherwise disappear from memory.

You can write a few lines about your day. SyStep responds briefly with:

1. A warm observation about what happened.
2. One realistic human effect of that moment.
3. At most one optional question, only when it helps you reflect.

Over time, the app groups recurring moments as **gentle patterns**, not productivity targets or scores.

## Live demo

**https://nasreddinloukriz.github.io/SyStep/** — no account, no API key, no
setup. The demo runs the local dialogue engine and an encrypted local vault in
the browser; nothing is sent to a model. Source is MIT:
https://github.com/NasreddineLoukriz/SyStep

## Download

- **Linux** — [`SyStep-linux-x64-v1.0.0.tar.gz`](https://github.com/NasreddineLoukriz/SyStep/releases/download/v1.0.0/SyStep-linux-x64-v1.0.0.tar.gz): extract and run `./bundle/systep`.

- **Android** — [`SyStep-android-arm64-v1.0.0.apk`](https://github.com/NasreddineLoukriz/SyStep/releases/download/v1.0.0/SyStep-android-arm64-v1.0.0.apk): allow "install unknown apps", then open the APK. Debug-signed; not a store build.

- Checksums: [`SHA256SUMS`](https://github.com/NasreddineLoukriz/SyStep/releases/download/v1.0.0/SHA256SUMS).

## Privacy and transparent cloud handoff

Reflection can be personal. Privacy in SyStep supports honest reflection; it is not the product's headline and it is not a promise of perfect detection.

Before a Gemini request, SyStep applies local guard rules and sends the guard-transformed copy. Under every user message, the app provides an expandable **"What was sent to Gemini"** card so the user can inspect the cloud-bound text. The Privacy Shield shows a session's original local text, transformed copy and storage state.

```
 you write                                                    you read
    │                                                           ▲
    ▼                                                           │
┌──────────────────────┐ transformed copy  ┌───────────────┐   │ local display
│ local privacy guard  │ ─────────────────►│ Gemini        │ ──┘
│ rules + optional PII │                   │               │
│ model               │                   └───────────────┘
└──────────┬───────────┘
           │ original + transformed record
           ▼
┌──────────────────────┐
│ EncryptedStoragePort │  SyCore server when reachable, or local fallback
└──────────────────────┘
```

The guard uses `sycore_guard` rules, with an optional Decima PII model on Android/Linux. If local processing itself fails, Gemini is not called. The transparent handoff card is an audit aid, **not** a guarantee that every sensitive value was detected. Do not enter passwords, one-time codes, recovery phrases, private keys or API keys in the conversation.

## Architecture

SyStep uses a hexagonal (ports and adapters) architecture with BLoC for state.

- **Ports** (`lib/src/core/domain/ports`) define what the app needs: `PrivacyGuardPort`, `DialogueEnginePort`, `EncryptedStoragePort`, and others.
- **Adapters** (`lib/src/core/infrastructure/adapters`) implement them: `SycoreGuardAdapter` and `LocalFallbackGuardAdapter` for redaction, `GeminiDialogueAdapter` and `LocalDialogueEngine` for dialogue, `SyCoreVaultAdapter` and `LocalFallbackVaultAdapter` for storage.
- **Features** (`lib/src/features`) hold the logic and screens: dialogue (evening chat), habits, privacy.
- **Dependency injection** with `get_it` (`lib/src/core/infrastructure/config/service_locator.dart`). Adapters can be replaced at runtime, so a new Gemini key or SyCore URL applies immediately without a restart.
- **Responsive UI**: a bottom navigation bar below 768 px, a side navigation rail from 768 px (extended from 1100 px), and content limited to 820 px. Arabic (RTL) and English (LTR) are both supported.

Fallbacks keep the app usable offline: without a Gemini key the local dialogue engine answers, and without a reachable SyCore server the local fallback vault stores the data.

## Run it

Requirements: Flutter 3.50 (developed on 3.50.1).

```bash
flutter pub get
flutter run -d linux      # or: flutter run -d chrome
```

Then open **Settings** (gear icon in the top bar) and paste your `GEMINI_API_KEY` and, optionally, your `SYCORE_SERVER_URL` (default `http://127.0.0.1:8787`). Both apply immediately when you save. Without a key the app still runs with the local dialogue engine.

On Android or Linux, Settings also offers an optional **Decima** download. It fetches a pinned revision of the public [`amyrmahdy/decima-pii`](https://huggingface.co/amyrmahdy/decima-pii) model directly to app-local storage after an explicit user action. The 182 MB model is never committed to this repository and is never included in the Web build. Core `sycore_guard` rules remain active before the download, while the model warms, and after a model failure.

You can also copy `.env.example` to `.env` for local development, but `.env` is git-ignored and is not bundled in builds. Use the Settings dialog instead.

Quality checks:

```bash
flutter analyze
flutter test
```

Web build:

```bash
flutter build web --release   # output in build/web
flutter build apk --release --target-platform android-arm64   # Decima-compatible Android release
```

The web build contains no API key. Each visitor enters their own key in Settings.

## Built with Kiro

The whole project was developed with Kiro using spec-driven development. The specs are in [`.kiro/specs/`](.kiro/specs):

- `systep`: the original requirements, design and task list.
- `comprehensive-fixes`: requirements and design for fixing compilation errors and deprecated imports after the BLoC refactor.
- `flutter-350-compatibility`: Flutter 3.50 migration, secret handling, runtime settings and the real privacy pipeline, written as a bugfix spec (`bugfix.md`, `design.md`, `tasks.md`).

## Pre-existing code disclosure

SyStep is a new application, built during Kiroween 2026 with Kiro. It uses two open-source packages that the developer created before the hackathon, as external dependencies declared in `pubspec.yaml`:

| Package | Repository | Role in SyStep |
|---|---|---|
| `sycore_client` (from the SyCore monorepo, `packages/sycore_client`) | [NasreddineLoukriz/SyCore](https://github.com/NasreddineLoukriz/SyCore) | End-to-end encrypted storage client (AES-256-GCM) used by `SyCoreVaultAdapter`. |
| `sycore_guard` v0.5.0 | [NasreddineLoukriz/sycore_guard](https://github.com/NasreddineLoukriz/sycore_guard) | Local rules, arbiter, egress/ingress protection, masking and local rehydration. |
| `sycore_guard_decima` v0.5.0 | [sycore_guard_decima package](https://github.com/NasreddineLoukriz/sycore_guard/tree/v0.5.0/packages/sycore_guard_decima) | Optional Android/Linux bridge for the locally downloaded Decima ONNX model. |

No source code from these packages is copied into this repository.

Note on `sycore_guard`: `SycoreGuardAdapter` calls the v0.5.0 package directly. The optional Decima model is not bundled and is disabled by default; it becomes active only after a user downloads it from Settings on Android/Linux.

Some UI components and the design-system structure were inspired by the developer's `elfulk` project, as noted in the source comments. They were written for SyStep.

## Known limitations

- **Redaction is layered, not a guarantee.** `sycore_guard` v0.5.0 applies local formal and language rules before egress and on ingress. Arabic kinship/context rules can pseudonymize a named person; arbitrary names and natural-language credential phrasing remain hard problems. The optional Decima model improves local PII detection on Android/Linux after its model files are downloaded, but it is not a credential detector. The pipeline sends the guard-transformed text to Gemini, not a guarantee that every personal value was detected.
- **Local vault key protection is limited.** `LocalFallbackVaultAdapter` now encrypts each record with AES-256-GCM and authenticated associated data. Its device-local key is not yet backed by an operating-system keystore, so this is weaker than hardware-backed key protection. SyCore remains the stronger remote-vault path when reachable.
- **SyCore history does not persist across restarts.** The SyCore adapter registers a new account on every launch, so earlier sessions stored on the server are not reopened. Sessions stored by the local fallback vault do persist.
- **Decima is optional.** Its pinned local model download is about 182 MB and may use up to 945 MB RAM while warming. It is not enabled on Web or iOS. Android builds using Decima must target arm64 because that is the published `hf_tokenizers` prebuilt. Use `--target-platform android-arm64`; a default universal APK also requests 32-bit Android assets and will fail.
- **The Gemini key is stored on the device without encryption** (Hive, or browser storage on the web).
- **The Steps tab shows sample habits.** Automatic habit discovery is not connected to the UI yet.
- **App text is Arabic.** The AR/EN switch changes direction and Material component text, not the app's own strings.
- **Crisis detection** is a keyword check that shows a fixed local message. It is not a clinical tool.
- Developed and run on Linux desktop; the web build compiles but was not exercised across browsers.

## License

[MIT](LICENSE) © 2026 Nasreddine Loukriz
