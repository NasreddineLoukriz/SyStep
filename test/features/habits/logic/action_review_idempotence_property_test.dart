import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';

import '../../../helpers/fakes.dart';

final _reflectionAnchor = DateTime.utc(2026, 3, 15, 20, 30);

void main() {
  /// **Validates: Requirements 1.3, 2.1**
  test('Feature: real-gentle-patterns, Property 7: '
      'Action-record persistence is retry-idempotent', () async {
    var generatedCases = 0;

    await forAllAsync(
      (
        int actionCount,
        List<int> selectionFlags,
        int failurePositionSeed,
      ) async {
        generatedCases++;
        final storage = MemoryEncryptedStorage();
        final cubit = ActionReviewCubit(
          habitDetection: LocalHabitDetection(vault: storage),
        );
        final reflectedAt = _reflectionAnchor.add(
          Duration(minutes: generatedCases),
        );
        final reflectionId = 'reflection-$generatedCases';

        await cubit.beginReview(
          reflectionId: reflectionId,
          reflection: _reflection(actionCount),
          reflectedAt: reflectedAt,
        );

        final candidates = _reviewingActions(cubit);
        final acceptedIds = <String>{
          for (var index = 0; index < candidates.length; index++)
            if (selectionFlags[index] == 1) candidates[index].id,
        };
        if (acceptedIds.isEmpty) {
          acceptedIds.add(candidates.first.id);
        }
        final accepted = candidates
            .where((candidate) => acceptedIds.contains(candidate.id))
            .toList(growable: false);
        final failurePosition = failurePositionSeed % accepted.length + 1;
        storage.failingWriteAttempts.add(failurePosition);

        await cubit.confirm(acceptedIds);

        expect(
          cubit.state.maybeWhen(error: (_, _) => true, orElse: () => false),
          isTrue,
          reason:
              'The generated write failure must leave confirmation retryable.',
        );
        expect(
          storage.writeAttempts
              .where((attempt) => attempt.failed)
              .map((attempt) => attempt.attempt),
          contains(failurePosition),
        );

        await cubit.retry();

        expect(
          cubit.state.maybeWhen(complete: () => true, orElse: () => false),
          isTrue,
        );

        final expectedRecordKeys = accepted
            .map(
              (candidate) =>
                  'gentle_action_v1_${_actionRecordId(candidate.id)}',
            )
            .toSet();
        final retainedActionKeys = storage.retainedValues.keys
            .where((key) => key.startsWith('gentle_action_v1_'))
            .toList(growable: false);

        expect(retainedActionKeys.toSet(), expectedRecordKeys);
        for (final recordKey in expectedRecordKeys) {
          expect(
            retainedActionKeys.where((key) => key == recordKey),
            hasLength(1),
            reason:
                'Retrying after write $failurePosition must retain no more '
                'than one action record for each accepted extracted action.',
          );
        }
        expect(
          storage.writeAttempts.length,
          greaterThan(accepted.length),
          reason: 'The generated failure must be followed by a retry.',
        );

        await cubit.close();
        return true;
      },
      <Generator<dynamic>>[
        Gen.interval(1, 8),
        Gen.array(Gen.interval(0, 1), minLength: 8, maxLength: 8),
        Gen.interval(0, 7),
      ],
      numRuns: 100,
      seed: 'real-gentle-patterns-action-review-idempotence-property-7',
    );

    expect(generatedCases, 100);
  });
}

String _reflection(int actionCount) => List<String>.generate(
  actionCount,
  (index) => 'I took a quiet step $index',
).join('. ');

List<ExtractedAction> _reviewingActions(ActionReviewCubit cubit) =>
    cubit.state.maybeWhen(
      reviewing: (_, _, actions) => actions,
      orElse: () => fail('Expected extraction to produce reviewing candidates'),
    );

String _actionRecordId(String candidateId) => base64UrlEncode(
  sha256
      .convert(utf8.encode('gentle_action_record_v1|$candidateId'))
      .bytes
      .sublist(0, 24),
).replaceAll('=', '');
