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
  /// **Validates: Requirements 1.3, 1.4, 2.1**
  test('Feature: real-gentle-patterns, Property 2: '
      'Confirmation persists exactly the accepted review subset', () async {
    var generatedCases = 0;

    await forAllAsync(
      (List<int> candidateTokens, int selectionMask) async {
        generatedCases++;
        final reflectedAt = _reflectionAnchor.add(
          Duration(minutes: generatedCases),
        );
        final reflectionId = 'reflection-$generatedCases';
        final storage = MemoryEncryptedStorage();
        final cubit = ActionReviewCubit(
          habitDetection: LocalHabitDetection(vault: storage),
        );
        addTearDown(cubit.close);

        await cubit.beginReview(
          reflectionId: reflectionId,
          reflection: _reflectionFor(
            caseNumber: generatedCases,
            candidateTokens: candidateTokens,
          ),
          reflectedAt: reflectedAt,
        );

        final candidates = _reviewCandidates(cubit.state);
        final acceptedIds = <String>{
          for (final entry in candidates.indexed)
            if ((selectionMask & (1 << entry.$1)) != 0) entry.$2.id,
        };

        await cubit.confirm(acceptedIds);

        final expectedRecordsByKey = <String, ExtractedAction>{
          for (final candidate in candidates)
            if (acceptedIds.contains(candidate.id))
              _actionKey(candidate.id): candidate,
        };
        final actionWrites = storage.writeAttempts
            .where((write) => write.key.startsWith('gentle_action_v1_'))
            .toList(growable: false);

        expect(
          actionWrites,
          hasLength(expectedRecordsByKey.length),
          reason:
              'Confirmation must write exactly one encrypted action record '
              'for each selected review candidate.',
        );
        expect(
          actionWrites.map((write) => write.key),
          unorderedEquals(expectedRecordsByKey.keys),
          reason:
              'Confirmation must not write an encrypted action record for '
              'an unselected review candidate.',
        );

        for (final write in actionWrites) {
          expect(write.failed, isFalse);
          final candidate = expectedRecordsByKey[write.key]!;
          final record =
              storage.retainedValues[write.key]! as Map<String, dynamic>;
          expect(record['reflectionId'], reflectionId);
          expect(record['description'], candidate.description);
          expect(
            record['normalizedDescription'],
            candidate.description
                .trim()
                .replaceAll(RegExp(r'\s+'), ' ')
                .toLowerCase(),
          );
          expect(record['reflectedAt'], reflectedAt.toIso8601String());
        }

        await cubit.close();
        return true;
      },
      <Generator<dynamic>>[
        Gen.array(Gen.interval(0, 999), minLength: 0, maxLength: 12),
        Gen.interval(0, (1 << 12) - 1),
      ],
      numRuns: 100,
      seed: 'real-gentle-patterns-confirmation-property-2',
    );

    expect(generatedCases, 100);
  });
}

String _reflectionFor({
  required int caseNumber,
  required List<int> candidateTokens,
}) => candidateTokens.indexed
    .map(
      (entry) =>
          'I completed gentle action $caseNumber ${entry.$1} ${entry.$2}.',
    )
    .join(' ');

List<ExtractedAction> _reviewCandidates(ActionReviewState state) => state.when(
  idle: () => fail('Expected a completed local action review'),
  extracting: () => fail('Expected extraction to complete before confirmation'),
  reviewing: (_, _, actions) => actions,
  saving: () => fail('Expected confirmation to complete'),
  complete: () => <ExtractedAction>[],
  error: (_, _) => fail('Expected confirmation to succeed'),
);

String _actionKey(String candidateId) =>
    'gentle_action_v1_${_compactDigest('gentle_action_record_v1|$candidateId')}';

String _compactDigest(String value) => base64UrlEncode(
  sha256.convert(utf8.encode(value)).bytes.sublist(0, 24),
).replaceAll('=', '');
