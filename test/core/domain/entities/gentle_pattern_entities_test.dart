import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/domain/entities/action_record.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/domain/entities/hidden_pattern_state.dart';

void main() {
  group('gentle pattern domain entities', () {
    test('keeps extraction candidates in memory with stable review data', () {
      const action = ExtractedAction(
        id: 'candidate-1',
        description: 'Took a short walk',
        normalizedDescription: 'took a short walk',
      );

      expect(action.id, 'candidate-1');
      expect(action.description, 'Took a short walk');
      expect(action.normalizedDescription, 'took a short walk');
    });

    test('round-trips action-record provenance through storage data', () {
      final reflectedAt = DateTime.parse('2026-03-15T20:30:00.000Z');
      final record = ActionRecord(
        id: 'candidate-1',
        reflectionId: 'reflection-1',
        description: 'Took a short walk',
        normalizedDescription: 'took a short walk',
        reflectedAt: reflectedAt,
      );

      final restored = ActionRecord.fromJson(record.toJson());

      expect(restored.id, record.id);
      expect(restored.reflectionId, record.reflectionId);
      expect(restored.description, record.description);
      expect(restored.normalizedDescription, record.normalizedDescription);
      expect(restored.reflectedAt, record.reflectedAt);
    });

    test('retains pattern provenance without an exposed occurrence count', () {
      final pattern = GentlePattern(
        id: 'opaque-pattern-id',
        sourceActionRecordIds: const ['record-3', 'record-2', 'record-1'],
        firstObservedAt: DateTime.parse('2026-03-10T20:30:00.000Z'),
        lastObservedAt: DateTime.parse('2026-03-15T20:30:00.000Z'),
        observationKey: 'gentlePatternObservation',
      );

      expect(pattern.sourceActionRecordIds, [
        'record-3',
        'record-2',
        'record-1',
      ]);
      expect(pattern.observationKey, 'gentlePatternObservation');
    });

    test('round-trips hidden pattern state without action history', () {
      final hiddenAt = DateTime.parse('2026-03-15T21:00:00.000Z');
      final state = HiddenPatternState(
        patternId: 'opaque-pattern-id',
        hiddenAt: hiddenAt,
      );

      final restored = HiddenPatternState.fromJson(state.toJson());

      expect(restored.patternId, state.patternId);
      expect(restored.hiddenAt, state.hiddenAt);
      expect(restored.toJson().containsKey('sourceActionRecordIds'), isFalse);
    });
  });
}
