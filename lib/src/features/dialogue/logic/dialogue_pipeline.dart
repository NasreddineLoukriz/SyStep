import 'package:systep/src/core/domain/entities/dialogue_message.dart';
import 'package:systep/src/core/domain/entities/redaction_map.dart';
import 'package:systep/src/core/domain/ports/dialogue_engine_port.dart';
import 'package:systep/src/core/domain/ports/privacy_guard_port.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';

/// Result of sending one user message through the privacy pipeline.
sealed class PipelineResult {
  const PipelineResult();
}

/// The engine replied.
///
/// - [reply]: the engine's message exactly as received (may contain tokens
///   such as `[PERSON_1]`). Keep this one in the conversation history.
/// - [displayText]: the reply with names and numbers restored locally. Show
///   this one to the user. It must never be sent to the engine.
/// - [redactedText]: the redacted user message that was sent to the engine.
/// - [saved]: whether the exchange was stored through the encrypted storage.
/// - [provenance]: the encrypted session's local ID and recorded time, present
///   only after a successful encrypted save.
class PipelineReply extends PipelineResult {
  const PipelineReply({
    required this.reply,
    required this.redactedText,
    required this.displayText,
    required this.displayMetadata,
    required this.saved,
    this.provenance,
  }) : assert(
         (saved && provenance != null) || (!saved && provenance == null),
         'Only successfully saved replies may expose session provenance.',
       );

  final DialogueMessage reply;
  final String redactedText;
  final String displayText;

  /// Structured companion sections after local rehydration. This is for UI
  /// only; the tokenized [reply] remains the conversation history source.
  final Map<String, dynamic> displayMetadata;
  final bool saved;

  /// Local encrypted-session reference for post-reflection flows.
  ///
  /// It contains no raw, redacted, or reply content. A null value means the
  /// encrypted save did not complete, so no dependent local flow may begin.
  final SessionProvenance? provenance;
}

/// A crisis indicator was found locally. The engine was NOT called.
class PipelineCrisis extends PipelineResult {
  const PipelineCrisis(this.redactedText, this.localNotice);
  final String redactedText;
  final String localNotice;
}

enum PipelineFailureKind { redaction, crisisCheck, engine }

/// The pipeline failed closed. No raw text left the device.
class PipelineFailure extends PipelineResult {
  const PipelineFailure(this.kind, [this.redactedText]);
  final PipelineFailureKind kind;
  final String? redactedText;
}

/// Evening-tab message flow:
///
///   raw text -> PrivacyGuardPort (local redaction)
///            -> DialogueEnginePort (receives ONLY the redacted text)
///            -> local rehydration of the reply
///            -> EncryptedStoragePort (session saved encrypted)
///
/// Zero-leak invariant: the raw text is never passed to the dialogue engine.
/// The engine receives only `RedactionMap.redacted` and a history that the
/// caller built from redacted content. Rehydration and saving happen after
/// the engine call and stay on the device.
///
/// The pipeline never logs [rawText] or crisis `detectedText`, and never
/// exposes exception messages (they may contain adapter details).
class DialoguePipeline {
  DialoguePipeline({
    required PrivacyGuardPort guard,
    required DialogueEnginePort Function() engine,
    SessionRecorder? recorder,
  }) : _guard = guard,
       _engine = engine,
       _recorder = recorder;

  final PrivacyGuardPort _guard;

  /// Resolved lazily on every send so a re-registered engine (for example
  /// after the API key changed) is picked up immediately.
  final DialogueEnginePort Function() _engine;

  final SessionRecorder? _recorder;

  /// Fixed local message shown when a crisis indicator is detected.
  static const String crisisNotice =
      'يبدو أنك تمرّ بوقت صعب. لست وحدك، وأنا هنا لأسمعك. '
      'إن كنت في خطر أو تفكّر في إيذاء نفسك، فتواصل الآن مع شخص تثق به '
      'أو مع خدمات الطوارئ أو خط المساعدة في بلدك.';

  /// Fixed local message shown when the pipeline fails.
  static const String failureNotice =
      'تعذّر إنشاء رد الآن. حاول مرة أخرى بعد قليل.';

  Future<PipelineResult> send(
    String rawText,
    List<DialogueMessage> redactedHistory,
  ) async {
    // 1. Local redaction. If it fails, fail closed: the engine is not called.
    final RedactionMap redactionMap;
    try {
      redactionMap = await _guard.redactSensitiveData(rawText);
    } catch (_) {
      return const PipelineFailure(PipelineFailureKind.redaction);
    }
    final String redacted = redactionMap.redacted;

    // 2. Local crisis check on the raw text. Stays on the device.
    try {
      final crisis = await _guard.detectCrisisIndicators(rawText);
      if (crisis != null) {
        return PipelineCrisis(redacted, crisisNotice);
      }
    } catch (_) {
      return PipelineFailure(PipelineFailureKind.crisisCheck, redacted);
    }

    // 3. The only call to the dialogue engine, with redacted text only.
    final DialogueMessage reply;
    try {
      reply = await _engine().generateResponse(redacted, redactedHistory);
    } catch (_) {
      return PipelineFailure(PipelineFailureKind.engine, redacted);
    }

    // 4. Restore names and numbers in the reply, locally. If it fails, show
    //    the reply with its tokens rather than losing it.
    var displayText = reply.content;
    try {
      displayText = await _guard.rehydrateSensitiveData(
        reply.content,
        redactionMap,
      );
    } catch (_) {
      // keep the tokenized reply
    }

    // Keep the companion UI sections readable too. The engine's original
    // metadata remains tokenized in [reply] for future cloud history.
    final displayMetadata = Map<String, dynamic>.from(
      reply.metadata ?? const {},
    );
    for (final key in ['reflection', 'impact', 'question']) {
      final value = displayMetadata[key];
      if (value is String && value.isNotEmpty) {
        try {
          displayMetadata[key] = await _guard.rehydrateSensitiveData(
            value,
            redactionMap,
          );
        } catch (_) {
          // Keep the tokenized section if local rehydration fails.
        }
      }
    }
    final actions = displayMetadata['detectedActions'];
    if (actions is List) {
      final displayActions = <String>[];
      for (final action in actions.whereType<String>()) {
        try {
          displayActions.add(
            await _guard.rehydrateSensitiveData(action, redactionMap),
          );
        } catch (_) {
          displayActions.add(action);
        }
      }
      displayMetadata['detectedActions'] = displayActions;
    }

    // 5. Save the exchange encrypted. A storage failure must not lose the
    //    reply the user is waiting for.
    var saved = false;
    SessionProvenance? provenance;
    final recorder = _recorder;
    if (recorder != null) {
      try {
        final session = await recorder.record(
          original: rawText,
          redacted: redacted,
          replyRedacted: reply.content,
          reply: displayText,
        );
        saved = true;
        provenance = session.provenance;
      } catch (_) {
        // Reported through PipelineReply.saved. Without a completed encrypted
        // record there is no stable provenance for a dependent local flow.
      }
    }

    return PipelineReply(
      reply: reply,
      redactedText: redacted,
      displayText: displayText,
      displayMetadata: displayMetadata,
      saved: saved,
      provenance: provenance,
    );
  }
}
