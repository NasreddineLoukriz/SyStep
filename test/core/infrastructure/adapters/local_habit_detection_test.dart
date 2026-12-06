import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';

import '../../../helpers/fakes.dart';

void main() {
  group('LocalHabitDetection', () {
    late MemoryEncryptedStorage storage;
    late LocalHabitDetection detection;
    final evaluatedAt = DateTime.utc(2026, 3, 15, 20, 30);

    setUp(() {
      storage = MemoryEncryptedStorage();
      detection = LocalHabitDetection(
        vault: storage,
        clock: () => DateTime.utc(2026, 3, 15, 21),
      );
    });

    test(
      'extracts local review candidates deterministically before storage',
      () async {
        final first = await detection.extractActions(
          reflection: 'I took a short walk.\nI called my friend.',
          reflectedAt: evaluatedAt,
        );
        final second = await detection.extractActions(
          reflection: 'I took a short walk.\nI called my friend.',
          reflectedAt: evaluatedAt,
        );

        expect(first.map((action) => action.description), [
          'I took a short walk',
          'I called my friend',
        ]);
        expect(first.map((action) => action.normalizedDescription), [
          'i took a short walk',
          'i called my friend',
        ]);
        expect(
          first.map((action) => action.id),
          second.map((action) => action.id),
        );
        expect(storage.data, isEmpty);
      },
    );

    test(
      'writes accepted records idempotently under versioned provenance keys',
      () async {
        const accepted = ExtractedAction(
          id: 'review-candidate-1',
          description: '  I   took a short walk  ',
          normalizedDescription: 'ignored by adapter',
        );

        await detection.saveAcceptedActions(
          reflectionId: 'reflection-1',
          reflectedAt: evaluatedAt,
          accepted: [accepted],
        );
        await detection.saveAcceptedActions(
          reflectionId: 'reflection-1',
          reflectedAt: evaluatedAt,
          accepted: [accepted],
        );

        final keys = await storage.getAllKeys();
        expect(keys, hasLength(1));
        expect(keys.single, startsWith('gentle_action_v1_'));
        expect(keys.single, isNot(startsWith('action_')));

        final record = await storage.retrieveDecrypted(keys.single) as Map;
        expect(record['reflectionId'], 'reflection-1');
        expect(record['description'], 'I   took a short walk');
        expect(record['normalizedDescription'], 'i took a short walk');
      },
    );

    test(
      'evaluates retained records in a seven-day window and orders newest sources',
      () async {
        await _storeRecord(
          storage,
          id: 'old',
          reflectionId: 'old-reflection',
          description: 'I took a walk',
          reflectedAt: evaluatedAt.subtract(const Duration(days: 8)),
        );
        await _storeRecord(
          storage,
          id: 'first',
          reflectionId: 'reflection-1',
          description: 'I Took  A Walk',
          reflectedAt: evaluatedAt.subtract(const Duration(days: 6)),
        );
        await _storeRecord(
          storage,
          id: 'second',
          reflectionId: 'reflection-2',
          description: 'i took a walk',
          reflectedAt: evaluatedAt.subtract(const Duration(days: 2)),
        );
        await _storeRecord(
          storage,
          id: 'newest',
          reflectionId: 'reflection-3',
          description: 'I took a walk',
          reflectedAt: evaluatedAt.subtract(const Duration(hours: 1)),
        );
        await storage.storeEncrypted('action_legacy', {
          'description': 'sample',
        });
        await storage.storeEncrypted('gentle_action_v1_broken', {
          'not': 'a record',
        });

        final patterns = await detection.detectGentlePatterns(
          evaluatedAt: evaluatedAt,
        );

        expect(patterns, hasLength(1));
        expect(patterns.single.sourceActionRecordIds, [
          'newest',
          'second',
          'first',
        ]);
        expect(
          patterns.single.firstObservedAt,
          evaluatedAt.subtract(const Duration(days: 6)),
        );
        expect(
          patterns.single.lastObservedAt,
          evaluatedAt.subtract(const Duration(hours: 1)),
        );
        expect(patterns.single.observationKey, 'gentlePatternObservation');
      },
    );

    test(
      'persists hidden state and removes matching reflection provenance',
      () async {
        for (var index = 0; index < 3; index++) {
          await _storeRecord(
            storage,
            id: 'record-$index',
            reflectionId: index == 0 ? 'remove-me' : 'retain-me',
            description: 'I wrote in my journal',
            reflectedAt: evaluatedAt.subtract(Duration(days: index)),
          );
        }

        final initial = await detection.detectGentlePatterns(
          evaluatedAt: evaluatedAt,
        );
        expect(initial, hasLength(1));

        await detection.hidePattern(initial.single.id);
        expect(await detection.loadHiddenPatternIds(), {initial.single.id});
        expect(
          await detection.detectGentlePatterns(evaluatedAt: evaluatedAt),
          isEmpty,
        );
        expect(
          (await storage.getAllKeys()).singleWhere(
            (key) => key.startsWith('gentle_pattern_hidden_v1_'),
          ),
          'gentle_pattern_hidden_v1_${initial.single.id}',
        );

        await detection.restorePattern(initial.single.id);
        expect(await detection.loadHiddenPatternIds(), isEmpty);
        expect(
          await detection.detectGentlePatterns(evaluatedAt: evaluatedAt),
          hasLength(1),
        );

        await detection.removeActionsForReflection('remove-me');
        expect(
          await detection.detectGentlePatterns(evaluatedAt: evaluatedAt),
          isEmpty,
        );
      },
    );
  });
}

Future<void> _storeRecord(
  MemoryEncryptedStorage storage, {
  required String id,
  required String reflectionId,
  required String description,
  required DateTime reflectedAt,
}) => storage.storeEncrypted(
  'gentle_action_v1_$id',
  ActionRecord(
    id: id,
    reflectionId: reflectionId,
    description: description,
    normalizedDescription: description.toLowerCase(),
    reflectedAt: reflectedAt,
  ).toJson(),
);
