import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';

import '../../../helpers/fakes.dart';

final _evaluationAnchor = DateTime.utc(2026, 3, 15, 20, 30);
const _descriptions = <String>[
  'I took a short walk',
  'I wrote in my journal',
  'I called my friend',
  'I made a cup of tea',
];
const _removedReflectionId = 'reflection-remove';
const _retainedReflectionIds = <String>[
  'reflection-retain-a',
  'reflection-retain-b',
  'reflection-retain-c',
];

void main() {
  /// **Validates: Requirements 2.3, 2.4**
  test(
    'Feature: real-gentle-patterns, Property 5: '
    'Removing a reflection removes its provenance and recomputes display',
    () async {
      var generatedCollections = 0;

      await forAllAsync(
        (
          int evaluationOffsetMinutes,
          int removedRecordAgeMinutes,
          int retainedRecordAgeMinutes,
          List<List<dynamic>> generatedRecords,
        ) async {
          generatedCollections++;
          final evaluatedAt = _evaluationAnchor.add(
            Duration(minutes: evaluationOffsetMinutes),
          );
          final records = <ActionRecord>[
            _record(
              id: 'case-$generatedCollections-removed-anchor',
              reflectionId: _removedReflectionId,
              description: _descriptionVariant(0, 0),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: removedRecordAgeMinutes),
              ),
            ),
            _record(
              id: 'case-$generatedCollections-retained-anchor-a',
              reflectionId: _retainedReflectionIds[0],
              description: _descriptionVariant(1, 1),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: retainedRecordAgeMinutes),
              ),
            ),
            _record(
              id: 'case-$generatedCollections-retained-anchor-b',
              reflectionId: _retainedReflectionIds[1],
              description: _descriptionVariant(2, 2),
              reflectedAt: evaluatedAt,
            ),
            for (var index = 0; index < generatedRecords.length; index++)
              _record(
                id: 'case-$generatedCollections-record-$index',
                reflectionId: _reflectionId(generatedRecords[index][3] as int),
                description: _descriptionVariant(
                  generatedRecords[index][0] as int,
                  generatedRecords[index][1] as int,
                ),
                reflectedAt: evaluatedAt.add(
                  Duration(minutes: generatedRecords[index][2] as int),
                ),
              ),
          ];
          final retainedRecords = records
              .where((record) => record.reflectionId != _removedReflectionId)
              .toList(growable: false);
          final removedRecordIds = records
              .where((record) => record.reflectionId == _removedReflectionId)
              .map((record) => record.id)
              .toSet();
          final storage = await _storageWith(records);
          final detection = LocalHabitDetection(vault: storage);

          await detection.removeActionsForReflection(_removedReflectionId);
          final displayedAfterRemoval = await detection.detectGentlePatterns(
            evaluatedAt: evaluatedAt,
          );

          expect(
            displayedAfterRemoval.expand(
              (pattern) => pattern.sourceActionRecordIds,
            ),
            isNot(contains(anyOf(removedRecordIds))),
            reason:
                'No displayed pattern may retain provenance from the removed '
                'reflection.',
          );

          final freshStorage = await _storageWith(retainedRecords);
          final freshPatterns = await LocalHabitDetection(
            vault: freshStorage,
          ).detectGentlePatterns(evaluatedAt: evaluatedAt);
          _expectSamePatterns(displayedAfterRemoval, freshPatterns);

          return true;
        },
        <Generator<dynamic>>[
          Gen.interval(-720, 720),
          Gen.interval(0, 7 * 24 * 60),
          Gen.interval(0, 7 * 24 * 60),
          Gen.array(
            Gen.tuple(<Generator<dynamic>>[
              Gen.interval(0, _descriptions.length - 1),
              Gen.interval(0, 2),
              Gen.interval(-10 * 24 * 60, 2 * 24 * 60),
              Gen.interval(0, _retainedReflectionIds.length),
            ]),
            minLength: 0,
            maxLength: 18,
          ),
        ],
        numRuns: 100,
        seed: 'real-gentle-patterns-removal-property-5',
      );

      expect(generatedCollections, 100);
    },
  );
}

ActionRecord _record({
  required String id,
  required String reflectionId,
  required String description,
  required DateTime reflectedAt,
}) => ActionRecord(
  id: id,
  reflectionId: reflectionId,
  description: description,
  normalizedDescription: _normalize(description),
  reflectedAt: reflectedAt,
);

Future<MemoryEncryptedStorage> _storageWith(
  Iterable<ActionRecord> records,
) async {
  final storage = MemoryEncryptedStorage();
  for (final record in records) {
    await storage.storeEncrypted(
      'gentle_action_v1_${record.id}',
      record.toJson(),
    );
  }
  return storage;
}

String _reflectionId(int index) =>
    index == 0 ? _removedReflectionId : _retainedReflectionIds[index - 1];

String _descriptionVariant(int descriptionIndex, int style) {
  final description = _descriptions[descriptionIndex];
  return switch (style) {
    0 => '  $description  ',
    1 => description.toUpperCase().replaceAll(' ', '   '),
    _ => description.toLowerCase(),
  };
}

String _normalize(String description) =>
    description.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

void _expectSamePatterns(
  List<GentlePattern> actual,
  List<GentlePattern> expected,
) {
  expect(actual, hasLength(expected.length));
  for (var index = 0; index < expected.length; index++) {
    final actualPattern = actual[index];
    final expectedPattern = expected[index];
    expect(actualPattern.id, expectedPattern.id);
    expect(
      actualPattern.sourceActionRecordIds,
      orderedEquals(expectedPattern.sourceActionRecordIds),
    );
    expect(actualPattern.firstObservedAt, expectedPattern.firstObservedAt);
    expect(actualPattern.lastObservedAt, expectedPattern.lastObservedAt);
    expect(actualPattern.observationKey, expectedPattern.observationKey);
  }
}
