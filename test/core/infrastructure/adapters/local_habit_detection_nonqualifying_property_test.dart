import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';

import '../../../helpers/fakes.dart';

final _evaluationAnchor = DateTime.utc(2026, 3, 15, 20, 30);
const _descriptions = <String>[
  'I took a short walk',
  'I wrote in my journal',
  'I called my friend',
  'I made a cup of tea',
];

void main() {
  /// **Validates: Requirements 3.2**
  test(
    'Feature: real-gentle-patterns, Property 4: '
    'Nonqualifying groups remain absent',
    () async {
      var generatedGroups = 0;

      await forAllAsync(
        (
          int evaluationOffsetMinutes,
          int descriptionIndex,
          int retainedRecordCount,
          List<int> descriptionStyles,
          List<int> recordAgesInMinutes,
        ) async {
          generatedGroups++;
          final evaluatedAt = _evaluationAnchor.add(
            Duration(minutes: evaluationOffsetMinutes),
          );
          final description = _descriptions[descriptionIndex];
          final storage = MemoryEncryptedStorage();

          for (var index = 0; index < retainedRecordCount; index++) {
            final record = ActionRecord(
              id: 'case-$generatedGroups-record-$index',
              reflectionId: 'case-$generatedGroups-reflection-$index',
              description: _descriptionVariant(
                description,
                descriptionStyles[index],
              ),
              normalizedDescription: description.toLowerCase(),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: recordAgesInMinutes[index]),
              ),
            );
            await storage.storeEncrypted(
              'gentle_action_v1_${record.id}',
              record.toJson(),
            );
          }

          final patterns = await LocalHabitDetection(vault: storage)
              .detectGentlePatterns(evaluatedAt: evaluatedAt);

          expect(
            patterns,
            isEmpty,
            reason:
                'A normalized group with fewer than three retained records '
                'inside the seven-day window must not produce a pattern.',
          );
          return true;
        },
        <Generator<dynamic>>[
          Gen.interval(-720, 720),
          Gen.interval(0, _descriptions.length - 1),
          Gen.interval(1, 2),
          Gen.array(Gen.interval(0, 2), minLength: 2, maxLength: 2),
          Gen.array(
            Gen.interval(0, 7 * 24 * 60),
            minLength: 2,
            maxLength: 2,
          ),
        ],
        numRuns: 100,
        seed: 'real-gentle-patterns-nonqualifying-property-4',
      );

      expect(generatedGroups, 100);
    },
  );
}

String _descriptionVariant(String description, int style) => switch (style) {
  0 => '  $description  ',
  1 => description.toUpperCase().replaceAll(' ', '   '),
  _ => description.toLowerCase(),
};
