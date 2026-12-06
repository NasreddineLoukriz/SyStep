import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/crisis_indicator.dart';
import 'package:systep/src/core/domain/entities/dialogue_message.dart';
import 'package:systep/src/core/domain/entities/redaction_map.dart';
import 'package:systep/src/core/domain/ports/privacy_guard_port.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_guard_adapter.dart';
import 'package:systep/src/features/dialogue/logic/dialogue_pipeline.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';

import '../../helpers/fakes.dart';

const _raw = 'اسمي Ahmed ورقمي 0550123456';
const _redacted = 'اسمي [PERSON_1] ورقمي [PHONE_1]';

/// Guard with scripted behavior, used to test ordering and failure handling.
class _FakeGuard implements PrivacyGuardPort {
  _FakeGuard(this.events);

  final List<String> events;
  Object? redactError;
  Object? crisisError;
  Object? rehydrateError;
  CrisisIndicator? crisis;

  @override
  Future<RedactionMap> redactSensitiveData(String rawText) async {
    events.add('redact');
    if (redactError != null) throw redactError!;
    return RedactionMap(
      original: rawText,
      redacted: _redacted,
      maskingMap: const {},
      createdAt: DateTime(2026),
      localValues: const {'[PERSON_1]': 'Ahmed', '[PHONE_1]': '0550123456'},
    );
  }

  @override
  Future<CrisisIndicator?> detectCrisisIndicators(String text) async {
    events.add('crisis');
    if (crisisError != null) throw crisisError!;
    return crisis;
  }

  @override
  Future<String> rehydrateSensitiveData(
    String redactedText,
    RedactionMap redactionMap,
  ) async {
    events.add('rehydrate');
    if (rehydrateError != null) throw rehydrateError!;
    return redactionMap.rehydrate(redactedText);
  }
}

CrisisIndicator _crisis() => CrisisIndicator(
  id: 'c1',
  detectedText: _raw,
  matchedKeywords: const ['x'],
  severity: 0.9,
  detectedAt: DateTime(2026),
);

void main() {
  late List<String> events;
  late _FakeGuard guard;
  late MemoryEncryptedStorage storage;
  late SessionRecorder recorder;

  setUp(() {
    events = [];
    guard = _FakeGuard(events);
    storage = MemoryEncryptedStorage();
    recorder = SessionRecorder(() => storage);
  });

  RecordingEngine engineFor({String reply = 'reply', Object? error}) =>
      RecordingEngine(
        replyText: reply,
        error: error,
        onCall: () => events.add('engine'),
      );

  group('ordering and zero-leak', () {
    test('redacts first and sends ONLY redacted text to the engine', () async {
      final engine = engineFor();
      final pipeline = DialoguePipeline(guard: guard, engine: () => engine);
      final history = [
        DialogueMessage(
          id: 'h1',
          role: 'user',
          content: 'سابق [PERSON_1]',
          timestamp: DateTime(2026),
        ),
      ];

      final result = await pipeline.send(_raw, history);

      expect(events.take(3), ['redact', 'crisis', 'engine']);
      expect(engine.receivedMessages, [_redacted]);
      expect(engine.receivedMessages.single, isNot(contains('Ahmed')));
      expect(engine.receivedMessages.single, isNot(contains('0550123456')));
      expect(engine.receivedHistories.single, same(history));
      expect(result, isA<PipelineReply>());
      expect((result as PipelineReply).redactedText, _redacted);
      expect(result.reply.content, 'reply');
    });

    test(
      'with the REAL guard the engine never receives the raw values',
      () async {
        final engine = engineFor(reply: 'Nice to hear from you.');
        final pipeline = DialoguePipeline(
          guard: SycoreGuardAdapter(),
          engine: () => engine,
          recorder: recorder,
        );

        await pipeline.send(
          'My friend Ahmed called 0550123456, mail ahmed@example.com',
          const [],
        );

        final sent = engine.receivedMessages.single;
        expect(sent, isNot(contains('Ahmed')));
        expect(sent, isNot(contains('0550123456')));
        expect(sent, isNot(contains('ahmed@example.com')));
        expect(sent, contains('[PERSON_'));
      },
    );

    test(
      'fails closed when redaction throws: engine is never called',
      () async {
        guard.redactError = StateError('boom');
        final engine = engineFor();
        final pipeline = DialoguePipeline(
          guard: guard,
          engine: () => engine,
          recorder: recorder,
        );

        final result = await pipeline.send(_raw, const []);

        expect(result, isA<PipelineFailure>());
        expect((result as PipelineFailure).kind, PipelineFailureKind.redaction);
        expect(engine.receivedMessages, isEmpty);
        expect(storage.data, isEmpty);
      },
    );

    test(
      'crisis indicator stops the flow locally: engine is not called',
      () async {
        guard.crisis = _crisis();
        final engine = engineFor();
        final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

        final result = await pipeline.send(_raw, const []);

        expect(result, isA<PipelineCrisis>());
        expect(
          (result as PipelineCrisis).localNotice,
          DialoguePipeline.crisisNotice,
        );
        expect(result.localNotice, isNot(contains('Ahmed')));
        expect(engine.receivedMessages, isEmpty);
      },
    );

    test('fails closed when the crisis check throws', () async {
      guard.crisisError = StateError('boom');
      final engine = engineFor();
      final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

      final result = await pipeline.send(_raw, const []);

      expect(result, isA<PipelineFailure>());
      expect((result as PipelineFailure).kind, PipelineFailureKind.crisisCheck);
      expect(engine.receivedMessages, isEmpty);
    });

    test('engine failure returns PipelineFailure and saves nothing', () async {
      final engine = engineFor(error: Exception('secret-details-123'));
      final pipeline = DialoguePipeline(
        guard: guard,
        engine: () => engine,
        recorder: recorder,
      );

      final result = await pipeline.send(_raw, const []);

      expect(result, isA<PipelineFailure>());
      final failure = result as PipelineFailure;
      expect(failure.kind, PipelineFailureKind.engine);
      expect(failure.redactedText, _redacted);
      expect(DialoguePipeline.failureNotice, isNot(contains('secret')));
      expect(storage.data, isEmpty);
    });

    test('resolves the engine lazily on every send', () async {
      final first = engineFor();
      final second = engineFor();
      var current = first;
      final pipeline = DialoguePipeline(guard: guard, engine: () => current);

      await pipeline.send(_raw, const []);
      current = second;
      await pipeline.send(_raw, const []);

      expect(first.receivedMessages, hasLength(1));
      expect(second.receivedMessages, hasLength(1));
    });
  });

  test('rehydrates structured companion metadata for UI only', () async {
    final engine = RecordingEngine(
      replyText: 'fallback',
      metadata: const {
        'reflection': 'أحسنت يا [PERSON_1]',
        'impact': 'كان لذلك أثر هادئ.',
        'question': 'كيف شعرت؟',
        'detectedActions': ['الاهتمام بـ [PERSON_1]'],
      },
    );
    final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

    final result = await pipeline.send(_raw, const []) as PipelineReply;

    expect(result.displayMetadata['reflection'], 'أحسنت يا Ahmed');
    expect(result.displayMetadata['impact'], 'كان لذلك أثر هادئ.');
    expect(result.displayMetadata['question'], 'كيف شعرت؟');
    expect(result.displayMetadata['detectedActions'], ['الاهتمام بـ Ahmed']);
    // The reply retained for future model history stays tokenized.
    expect(result.reply.metadata!['reflection'], contains('[PERSON_1]'));
  });

  group('local rehydration', () {
    test('restores names and numbers in the displayed reply only', () async {
      final engine = engineFor(
        reply: 'سعدت بسماع أخبار [PERSON_1] على [PHONE_1]',
      );
      final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

      final result = await pipeline.send(_raw, const []) as PipelineReply;

      // What the user sees has the real values...
      expect(result.displayText, 'سعدت بسماع أخبار Ahmed على 0550123456');
      // ...while the message kept for the engine history stays tokenized.
      expect(result.reply.content, contains('[PERSON_1]'));
      expect(result.reply.content, isNot(contains('Ahmed')));
    });

    test('rehydration runs after the engine call', () async {
      final engine = engineFor();
      final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

      await pipeline.send(_raw, const []);

      expect(
        events.indexOf('rehydrate'),
        greaterThan(events.indexOf('engine')),
      );
    });

    test('if rehydration fails the tokenized reply is still shown', () async {
      guard.rehydrateError = StateError('boom');
      final engine = engineFor(reply: 'hi [PERSON_1]');
      final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

      final result = await pipeline.send(_raw, const []) as PipelineReply;

      expect(result.displayText, 'hi [PERSON_1]');
    });
  });

  group('v1.0.0 preservation around action review', () {
    // Validates: Requirements 5.2
    test(
      'keeps companion rendering unchanged when no review is started',
      () async {
        final engine = RecordingEngine(
          replyText: 'يسعدني أنك اهتممت بـ [PERSON_1].',
          metadata: const {
            'reflection': 'اهتمامك بـ [PERSON_1] كان لطيفاً.',
            'impact': 'قد يمنح ذلك لحظتك هدوءاً.',
            'question': 'كيف بدا ذلك لك؟',
            'detectedActions': ['الاهتمام بـ [PERSON_1]'],
          },
        );
        final pipeline = DialoguePipeline(guard: guard, engine: () => engine);

        final result = await pipeline.send(_raw, const []) as PipelineReply;

        expect(result.displayText, 'يسعدني أنك اهتممت بـ Ahmed.');
        expect(result.displayMetadata, {
          'reflection': 'اهتمامك بـ Ahmed كان لطيفاً.',
          'impact': 'قد يمنح ذلك لحظتك هدوءاً.',
          'question': 'كيف بدا ذلك لك؟',
          'detectedActions': ['الاهتمام بـ Ahmed'],
        });
        expect(result.reply.content, contains('[PERSON_1]'));
        expect(result.reply.metadata!['reflection'], contains('[PERSON_1]'));
        expect(engine.receivedMessages, [_redacted]);
      },
    );

    // Validates: Requirements 5.2, 5.3
    test(
      'keeps the local reflection for extraction after recording while the engine receives redacted text',
      () async {
        final habitDetection = FakeHabitDetectionPort();
        final reviewCubit = ActionReviewCubit(habitDetection: habitDetection);
        final engine = engineFor(reply: 'شكراً لمشاركتك يا [PERSON_1].');
        final pipeline = DialoguePipeline(
          guard: guard,
          engine: () => engine,
          recorder: recorder,
        );

        final result = await pipeline.send(_raw, const []) as PipelineReply;
        final provenance = result.provenance;
        expect(provenance, isNotNull);
        final recordedProvenance = provenance!;

        // This is the post-recording handoff used by the evening screen.
        await reviewCubit.beginReview(
          reflectionId: recordedProvenance.sessionId,
          reflection: _raw,
          reflectedAt: recordedProvenance.recordedAt,
        );

        expect(engine.receivedMessages, [_redacted]);
        expect(engine.receivedMessages.single, isNot(contains('Ahmed')));
        expect(engine.receivedMessages.single, isNot(contains('0550123456')));
        expect(habitDetection.extractionCalls, hasLength(1));
        expect(habitDetection.extractionCalls.single.reflection, _raw);
        expect(
          habitDetection.extractionCalls.single.reflectedAt,
          recordedProvenance.recordedAt,
        );
        expect(habitDetection.saveAcceptedActionsCalls, isEmpty);
        expect(
          reviewCubit.state.maybeWhen(
            complete: () => true,
            orElse: () => false,
          ),
          isTrue,
        );

        final snapshot = recorder.latest.value!;
        expect(snapshot.provenance.sessionId, recordedProvenance.sessionId);
        expect(snapshot.provenance.recordedAt, recordedProvenance.recordedAt);
        expect(snapshot.original, _raw);
        expect(snapshot.redacted, _redacted);
        expect(snapshot.replyRedacted, 'شكراً لمشاركتك يا [PERSON_1].');
        expect(snapshot.reply, 'شكراً لمشاركتك يا Ahmed.');
        expect(snapshot.encryptedText, isNotEmpty);
        expect(snapshot.encryptedText, isNot(contains('Ahmed')));

        await reviewCubit.close();
      },
    );
  });

  group('encrypted session saving', () {
    test('saves original, redacted and reply through the storage', () async {
      final engine = engineFor(reply: 'hello [PERSON_1]');
      final pipeline = DialoguePipeline(
        guard: guard,
        engine: () => engine,
        recorder: recorder,
      );

      final result = await pipeline.send(_raw, const []) as PipelineReply;

      expect(result.saved, isTrue);
      expect(storage.data.keys.single, startsWith(SessionRecorder.keyPrefix));

      final stored =
          await storage.retrieveDecrypted(storage.data.keys.single) as Map;
      expect(stored['original'], _raw);
      expect(stored['redacted'], _redacted);
      expect(stored['replyRedacted'], 'hello [PERSON_1]');
      expect(stored['reply'], 'hello Ahmed');
      expect(result.provenance, isNotNull);
      expect(result.provenance!.sessionId, stored['id']);
      expect(
        result.provenance!.recordedAt,
        DateTime.parse(stored['createdAt'] as String),
      );

      // The engine still never saw the original.
      expect(engine.receivedMessages.single, isNot(contains('Ahmed')));
    });

    test('publishes the saved session as the latest one', () async {
      final pipeline = DialoguePipeline(
        guard: guard,
        engine: () => engineFor(),
        recorder: recorder,
      );

      await pipeline.send(_raw, const []);

      final latest = recorder.latest.value!;
      expect(latest.original, _raw);
      expect(latest.redacted, _redacted);
      expect(latest.encryptedText, isNotEmpty);
      // The stored form does not contain the raw text in clear.
      expect(latest.encryptedText, isNot(contains('Ahmed')));
    });

    test('a storage failure does not lose the reply', () async {
      storage.failWrites = true;
      final pipeline = DialoguePipeline(
        guard: guard,
        engine: () => engineFor(reply: 'still here'),
        recorder: recorder,
      );

      final result = await pipeline.send(_raw, const []) as PipelineReply;

      expect(result.saved, isFalse);
      expect(result.provenance, isNull);
      expect(result.displayText, 'still here');
      expect(recorder.latest.value, isNull);
    });

    test('works without a recorder (saved is false)', () async {
      final pipeline = DialoguePipeline(
        guard: guard,
        engine: () => engineFor(),
      );

      final result = await pipeline.send(_raw, const []) as PipelineReply;

      expect(result.saved, isFalse);
      expect(result.provenance, isNull);
    });
  });
}
