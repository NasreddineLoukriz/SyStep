import 'package:dartproptest/dartproptest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';

import '../../../helpers/fakes.dart';

final _evaluationAnchor = DateTime.utc(2026, 3, 15, 20, 30);
const _sevenDaysInMinutes = 7 * 24 * 60;
const _descriptions = <String>[
  'I took a short walk',
  'I wrote in my journal',
  'I called my friend',
  'I made a cup of tea',
];

void main() {
  test(
    'Feature: real-gentle-patterns, Property 3: '
    'Pattern provenance matches retained qualifying records',
    () async {
      var generatedCollections = 0;

      await forAllAsync(
        (
          int evaluationOffsetMinutes,
          int firstAnchorOffsetMinutes,
          int secondAnchorOffsetMinutes,
          int thirdAnchorOffsetMinutes,
          List<List<dynamic>> generatedRecords,
        ) async {
          generatedCollections++;
          final evaluatedAt = _evaluationAnchor.add(
            Duration(minutes: evaluationOffsetMinutes),
          );
          final records = <ActionRecord>[
            _record(
              id: 'case-$generatedCollections-anchor-0',
              description: _descriptionVariant(0, 0),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: firstAnchorOffsetMinutes),
              ),
            ),
            _record(
              id: 'case-$generatedCollections-anchor-1',
              description: _descriptionVariant(0, 1),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: secondAnchorOffsetMinutes),
              ),
            ),
            _record(
              id: 'case-$generatedCollections-anchor-2',
              description: _descriptionVariant(0, 2),
              reflectedAt: evaluatedAt.subtract(
                Duration(minutes: thirdAnchorOffsetMinutes),
              ),
            ),
            for (var index = 0; index < generatedRecords.length; index++)
              _record(
                id: 'case-$generatedCollections-record-$index',
                description: _descriptionVariant(
                  generatedRecords[index][0] as int,
                  generatedRecords[index][1] as int,
                ),
                reflectedAt: evaluatedAt.add(
                  Duration(minutes: generatedRecords[index][2] as int),
                ),
              ),
          ];

          final storage = MemoryEncryptedStorage();
          for (final record in records) {
            await storage.storeEncrypted(
              'gentle_action_v1_${record.id}',
              record.toJson(),
            );
          }

          final patterns = await LocalHabitDetection(vault: storage)
              .detectGentlePatterns(evaluatedAt: evaluatedAt);
          final expectedSourceIds = _qualifyingSourceIds(
            records: records,
            evaluatedAt: evaluatedAt,
          );

          expect(patterns, hasLength(expectedSourceIds.length));
          expect(
            patterns.map((pattern) => pattern.sourceActionRecordIds.toSet()),
            unorderedEquals(expectedSourceIds.values),
          );
          for (final pattern in patterns) {
            final sourceIds = pattern.sourceActionRecordIds;
            final actualSourceIds = sourceIds.toSet();
            expect(sourceIds, hasLength(actualSourceIds.length));
            expect(
              expectedSourceIds.values.any(
                (expectedIds) => _sameIds(expectedIds, actualSourceIds),
              ),
              isTrue,
              reason:
                  'A pattern must reference only the retained records with its '
                  'normalized description inside the seven-day window.',
            );
          }
          for (final expectedIds in expectedSourceIds.values) {
            expect(
              patterns
                  .where(
                    (pattern) => _sameIds(
                      expectedIds,
                      pattern.sourceActionRecordIds.toSet(),
                    ),
                  )
                  .length,
              1,
            );
          }

          return true;
        },
        <Generator<dynamic>>[
          Gen.interval(-720, 720),
          Gen.interval(0, _sevenDaysInMinutes),
          Gen.interval(0, _sevenDaysInMinutes),
          Gen.interval(0, _sevenDaysInMinutes),
          Gen.array(
            Gen.tuple(<Generator<dynamic>>[
              Gen.interval(0, _descriptions.length - 1),
              Gen.interval(0, 2),
              Gen.interval(-10 * 24 * 60, 2 * 24 * 60),
            ]),
            minLength: 0,
            maxLength: 18,
          ),
        ],
        numRuns: 100,
        seed: 'real-gentle-patterns-provenance-property-3',
      );

      expect(generatedCollections, 100);
    },
  );
}

ActionRecord _record({
  required String id,
  required String description,
  required DateTime reflectedAt,
}) => ActionRecord(
  id: id,
  reflectionId: 'reflection-$id',
  description: description,
  normalizedDescription: _normalize(description),
  reflectedAt: reflectedAt,
);

String _descriptionVariant(int descriptionIndex, int style) {
  final description = _descriptions[descriptionIndex];
  return switch (style) {
    0 => '  $description  ',
    1 => description.toUpperCase().replaceAll(' ', '   '),
    _ => description.toLowerCase(),
  };
}

Map<String, Set<String>> _qualifyingSourceIds({
  required Iterable<ActionRecord> records,
  required DateTime evaluatedAt,
}) {
  final windowStart = evaluatedAt.subtract(const Duration(days: 7));
  final sourceIdsByDescription = <String, Set<String>>{};

  for (final record in records) {
    if (record.reflectedAt.isBefore(windowStart) ||
        record.reflectedAt.isAfter(evaluatedAt)) {
      continue;
    }
    sourceIdsByDescription
        .putIfAbsent(_normalize(record.description), () => <String>{})
        .add(record.id);
  }

  sourceIdsByDescription.removeWhere((_, ids) => ids.length < 3);
  return sourceIdsByDescription;
}

String _normalize(String description) =>
    description.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

bool _sameIds(Set<String> expected, Set<String> actual) =>
    expected.length == actual.length && expected.containsAll(actual);
