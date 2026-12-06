import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';

import '../../../helpers/fakes.dart';

final _evaluationAnchor = DateTime.utc(2026, 3, 15, 20, 30);
const _hiddenPatternKeyPrefix = 'gentle_pattern_hidden_v1_';

void main() {
  /// **Validates: Requirements 4.1, 4.2, 4.3**
  test('Feature: real-gentle-patterns, Property 6: '
      'Hidden-pattern visibility round trip preserves eligibility', () async {
    var generatedCases = 0;

    await forAllAsync(
      (
        int patternCount,
        int hiddenMask,
        int targetSeed,
        int eligibilitySeed,
        List<int> actionCounts,
      ) async {
        generatedCases++;
        final evaluatedAt = _evaluationAnchor.add(
          Duration(minutes: generatedCases),
        );
        final targetIndex = targetSeed % patternCount;
        final targetStillQualifies = eligibilitySeed == 1;
        final storage = MemoryEncryptedStorage();
        final detector = LocalHabitDetection(
          vault: storage,
          clock: () => evaluatedAt,
        );
        final sourceIdsByPatternIndex = <int, List<String>>{};

        for (
          var patternIndex = 0;
          patternIndex < patternCount;
          patternIndex++
        ) {
          final sourceIds = <String>[];
          final actionCount = actionCounts[patternIndex];
          for (var actionIndex = 0; actionIndex < actionCount; actionIndex++) {
            final recordId =
                'case-$generatedCases-pattern-$patternIndex-action-$actionIndex';
            sourceIds.add(recordId);
            final description =
                'I kept gentle pattern $generatedCases $patternIndex';
            final record = ActionRecord(
              id: recordId,
              reflectionId: 'reflection-$generatedCases-$patternIndex',
              description: description,
              normalizedDescription: description.toLowerCase(),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: actionIndex + 1),
              ),
            );
            await storage.storeEncrypted(
              'gentle_action_v1_$recordId',
              record.toJson(),
            );
          }
          sourceIdsByPatternIndex[patternIndex] = sourceIds;
        }

        final eligiblePatterns = await detector.detectGentlePatterns(
          evaluatedAt: evaluatedAt,
        );
        expect(
          eligiblePatterns,
          hasLength(patternCount),
          reason:
              'Every generated pattern group has at least three '
              'retained in-window action records.',
        );
        final target = eligiblePatterns.singleWhere(
          (pattern) => pattern.sourceActionRecordIds.toSet().containsAll(
            sourceIdsByPatternIndex[targetIndex]!,
          ),
        );

        final initiallyHiddenIds = <String>{
          for (
            var patternIndex = 0;
            patternIndex < patternCount;
            patternIndex++
          )
            if (patternIndex != targetIndex &&
                (hiddenMask & (1 << patternIndex)) != 0)
              eligiblePatterns
                  .singleWhere(
                    (pattern) => pattern.sourceActionRecordIds
                        .toSet()
                        .containsAll(sourceIdsByPatternIndex[patternIndex]!),
                  )
                  .id,
        };
        for (final patternId in initiallyHiddenIds) {
          await detector.hidePattern(patternId);
        }

        final cubit = GentlePatternsCubit(
          habitDetection: detector,
          clock: () => evaluatedAt,
        );
        addTearDown(cubit.close);
        await cubit.loadPatterns();
        expect(_visiblePatternIds(cubit.state), contains(target.id));
        expect(
          _visiblePatternIds(cubit.state),
          isNot(contains(anyOf(initiallyHiddenIds))),
        );

        await cubit.hide(target.id);

        final hiddenKey = '$_hiddenPatternKeyPrefix${target.id}';
        final targetHiddenWrites = storage.writeAttempts
            .where((write) => write.key == hiddenKey)
            .toList(growable: false);
        expect(
          targetHiddenWrites,
          hasLength(1),
          reason: 'Hiding must write one encrypted local hidden-state entry.',
        );
        expect(targetHiddenWrites.single.failed, isFalse);
        expect(storage.retainedValues[hiddenKey], <String, dynamic>{
          'patternId': target.id,
          'hiddenAt': evaluatedAt.toIso8601String(),
        });
        expect(await storage.getEncryptedBytes(hiddenKey), isNotEmpty);
        expect(storage.hiddenPatternIds, contains(target.id));
        expect(
          _visiblePatternIds(cubit.state),
          isNot(contains(target.id)),
          reason:
              'A hidden qualifying observation must be omitted from display.',
        );

        if (!targetStillQualifies) {
          for (final sourceId in sourceIdsByPatternIndex[targetIndex]!) {
            await storage.delete('gentle_action_v1_$sourceId');
          }
        }

        await cubit.restore(target.id);

        final restoredVisibleIds = _visiblePatternIds(cubit.state);
        expect(storage.deletedKeys, contains(hiddenKey));
        expect(storage.hiddenPatternIds, isNot(contains(target.id)));
        expect(
          restoredVisibleIds.contains(target.id),
          targetStillQualifies,
          reason:
              'Restoring makes the observation displayable exactly when '
              'its retained action records still qualify.',
        );
        expect(restoredVisibleIds, isNot(contains(anyOf(initiallyHiddenIds))));

        await cubit.close();
        return true;
      },
      <Generator<dynamic>>[
        Gen.interval(1, 5),
        Gen.interval(0, (1 << 5) - 1),
        Gen.interval(0, 4),
        Gen.interval(0, 1),
        Gen.array(Gen.interval(3, 6), minLength: 5, maxLength: 5),
      ],
      numRuns: 100,
      seed: 'real-gentle-patterns-hidden-pattern-visibility-property-6',
    );

    expect(generatedCases, 100);
  });
}

Set<String> _visiblePatternIds(GentlePatternsState state) => state.maybeWhen(
  loaded: (patterns) => patterns.map((pattern) => pattern.id).toSet(),
  orElse: () =>
      fail('Expected a completed gentle-pattern visibility operation'),
);
