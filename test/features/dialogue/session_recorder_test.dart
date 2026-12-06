import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';

import '../../helpers/fakes.dart';

void main() {
  late MemoryEncryptedStorage storage;
  late SessionRecorder recorder;

  setUp(() {
    storage = MemoryEncryptedStorage();
    recorder = SessionRecorder(() => storage);
  });

  Future<SessionSnapshot> save(String original) => recorder.record(
    original: original,
    redacted: 'r:$original',
    replyRedacted: 'a:$original',
    reply: 'A:$original',
  );

  test('loadLatest returns null when nothing is stored', () async {
    expect(await recorder.loadLatest(), isNull);
    expect(recorder.latest.value, isNull);
  });

  test('loadLatest ignores keys that are not sessions', () async {
    await storage.storeEncrypted('other_key', {'x': 1});
    expect(await recorder.loadLatest(), isNull);
  });

  test('loadLatest returns the newest session', () async {
    await save('first');
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await save('second');

    final fresh = SessionRecorder(() => storage);
    final latest = await fresh.loadLatest();

    expect(latest!.original, 'second');
    expect(latest.redacted, 'r:second');
    expect(latest.reply, 'A:second');
    expect(fresh.latest.value!.original, 'second');
  });

  test('notifies listeners when a session is recorded', () async {
    var notifications = 0;
    recorder.latest.addListener(() => notifications++);

    await save('one');

    expect(notifications, 1);
    expect(recorder.latest.value!.original, 'one');
  });

  test('uses the storage that is registered NOW (lazy resolution)', () async {
    final second = MemoryEncryptedStorage();
    var current = storage;
    final lazy = SessionRecorder(() => current);

    await lazy.record(
      original: 'a',
      redacted: 'a',
      replyRedacted: 'a',
      reply: 'a',
    );
    current = second;
    await lazy.record(
      original: 'b',
      redacted: 'b',
      replyRedacted: 'b',
      reply: 'b',
    );

    expect(storage.data, hasLength(1));
    expect(second.data, hasLength(1));
  });

  test(
    'loadLatest returns null instead of throwing on storage errors',
    () async {
      final broken = SessionRecorder(() => throw StateError('no storage'));
      expect(await broken.loadLatest(), isNull);
    },
  );

  test('record propagates storage write errors to the caller', () async {
    storage.failWrites = true;
    expect(() => save('x'), throwsStateError);
  });

  test(
    'deletes only the requested encrypted session and returns its ID',
    () async {
      final first = await save('first');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final second = await save('second');

      final acceptedId = await recorder.deletePersistedSession(second.id);

      expect(acceptedId, second.id);
      expect(storage.data, contains('session_${first.id}'));
      expect(storage.data, isNot(contains('session_${second.id}')));
      expect(recorder.latest.value, isNull);
    },
  );

  test(
    'does not clear the latest snapshot when encrypted deletion fails',
    () async {
      final snapshot = await save('keep');
      storage.failDeletes = true;

      await expectLater(
        recorder.deletePersistedSession(snapshot.id),
        throwsStateError,
      );

      expect(recorder.latest.value!.id, snapshot.id);
      expect(storage.data, contains('session_${snapshot.id}'));
    },
  );
}
