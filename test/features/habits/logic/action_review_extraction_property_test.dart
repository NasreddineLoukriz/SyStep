import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';

import '../../../helpers/fakes.dart';

final _reflectionAnchor = DateTime.utc(2026, 3, 15, 20, 30);
const _actionDescriptions = <String>[
  'I took a short walk',
  'I drank a glass of water',
  'I wrote in my journal',
  'I called a friend',
  'I made a cup of tea',
];

void main() {
  /// **Validates: Requirements 1.1, 1.2**
  test(
    'Feature: real-gentle-patterns, Property 1: '
    'Review exposes every local extraction before persistence',
    () async {
      var generatedCases = 0;

      await forAllAsync(
        (
          int reflectionVariant,
          int reflectedAtOffsetMinutes,
          List<List<dynamic>> generatedActions,
        ) async {
          generatedCases++;
          final reflection =
              'Reflection $generatedCases: I noticed ${_reflectionTopics[reflectionVariant]}.';
          final reflectedAt = _reflectionAnchor.add(
            Duration(minutes: reflectedAtOffsetMinutes),
          );
          final candidates = <ExtractedAction>[
            for (var index = 0; index < generatedActions.length; index++)
              ExtractedAction(
                id: 'case-$generatedCases-action-$index',
                description: _descriptionVariant(
                  generatedActions[index][0] as int,
                  generatedActions[index][1] as int,
                ),
                normalizedDescription: _actionDescriptions[
                  generatedActions[index][0] as int
                ].toLowerCase(),
              ),
          ];
          final port = FakeHabitDetectionPort(extractedActions: candidates);
          final cubit = ActionReviewCubit(habitDetection: port);

          await cubit.beginReview(
            reflectionId: 'reflection-$generatedCases',
            reflection: reflection,
            reflectedAt: reflectedAt,
          );

          final isReviewing = cubit.state.maybeWhen(
            reviewing: (reflectionId, stateReflectedAt, actions) {
              expect(reflectionId, 'reflection-$generatedCases');
              expect(stateReflectedAt, reflectedAt);
              expect(
                actions.map((action) => action.id),
                orderedEquals(candidates.map((action) => action.id)),
              );
              expect(
                actions.map((action) => action.description),
                orderedEquals(candidates.map((action) => action.description)),
              );
              expect(
                actions.map((action) => action.normalizedDescription),
                orderedEquals(
                  candidates.map((action) => action.normalizedDescription),
                ),
              );
              return true;
            },
            orElse: () => false,
          );
          expect(
            isReviewing,
            isTrue,
            reason: 'Every non-empty local extraction must enter review.',
          );
          expect(port.saveAcceptedActionsCalls, isEmpty);
          expect(port.portCalls, equals(<String>['extractActions']));

          await cubit.close();
          return true;
        },
        <Generator<dynamic>>[
          Gen.interval(0, _reflectionTopics.length - 1),
          Gen.interval(-720, 720),
          Gen.array(
            Gen.tuple(<Generator<dynamic>>[
              Gen.interval(0, _actionDescriptions.length - 1),
              Gen.interval(0, 2),
            ]),
            minLength: 1,
            maxLength: 12,
          ),
        ],
        numRuns: 100,
        seed: 'real-gentle-patterns-review-extraction-property-1',
      );

      expect(generatedCases, 100);
    },
  );
}

const _reflectionTopics = <String>[
  'a small moment outside',
  'a pause with water',
  'a kind conversation',
  'a quiet note',
  'a gentle meal',
];

String _descriptionVariant(int descriptionIndex, int style) {
  final description = _actionDescriptions[descriptionIndex];
  return switch (style) {
    0 => description,
    1 => '  $description  ',
    _ => description.toUpperCase().replaceAll(' ', '   '),
  };
}
