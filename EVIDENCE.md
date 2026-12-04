# Evidence index

Factual pointers for the Kiroween 2026 submission. Every claim below can be
checked in this repository.

| Claim | Where |
|---|---|
| Built spec-first with Kiro | `.kiro/specs/systep/`, `flutter-350-compatibility/`, `comprehensive-fixes/`, `hackathon-submission/` |
| Development began 29 Nov 2026 | `.kiro/specs/systep/tasks.meta.json` execution timestamps |
| Steering rules | `.kiro/steering/{product,tech,structure}.md` |
| Agent hook | `.kiro/hooks/analyze-on-agent-stop.json` |
| Redaction runs before the network | `lib/src/features/dialogue/logic/dialogue_pipeline.dart` |
| Transparent handoff card | `lib/src/core/widgets/cloud_handoff_card.dart` |
| Encrypted local vault | `lib/src/core/infrastructure/adapters/local_fallback_vault_adapter.dart` |
| Blind-server client, wire v1 | `pubspec.yaml` → `sycore_client` `v0.1.0-alpha.3` |
| Test suite | `test/` — every commit passes `flutter analyze --fatal-infos` and `flutter test` |
| No committed secrets | history scan for `AQ.` / `AIza` / `ghp_` returns nothing |
