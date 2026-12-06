import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../domain/entities/action.dart';
import '../../domain/entities/action_record.dart';
import '../../domain/entities/extracted_action.dart';
import '../../domain/entities/gentle_pattern.dart';
import '../../domain/entities/hidden_pattern_state.dart';
import '../../domain/entities/habit.dart';
import '../../domain/ports/encrypted_storage_port.dart';
import '../../domain/ports/habit_detection_port.dart';

/// Locally extracts reviewed actions and derives gentle observations from the
/// retained, encrypted provenance records.
///
/// This adapter deliberately does not read legacy `action_` keys or persist
/// pattern snapshots. Every new record stays inside [EncryptedStoragePort].
class LocalHabitDetection extends HabitDetectionPort {
  LocalHabitDetection({
    required EncryptedStoragePort vault,
    DateTime Function()? clock,
  }) : _vault = vault,
       _clock = clock ?? DateTime.now;

  static const _actionKeyPrefix = 'gentle_action_v1_';
  static const _hiddenPatternKeyPrefix = 'gentle_pattern_hidden_v1_';
  static const _patternWindow = Duration(days: 7);
  static const _qualificationCount = 3;
  static const _observationKey = 'gentlePatternObservation';

  // SyCore resource IDs are limited to 64 characters. A 24-byte SHA-256
  // prefix is still opaque and collision-resistant (192 bits), while its
  // unpadded Base64URL form keeps both versioned action and hidden-state keys
  // within that boundary.

  final EncryptedStoragePort _vault;
  final DateTime Function() _clock;

  /// Splits a local reflection into reviewable, first-person action statements.
  ///
  /// The extraction is deterministic and local. The review state remains the
  /// final authority over what becomes an encrypted action record.
  @override
  Future<List<ExtractedAction>> extractActions({
    required String reflection,
    required DateTime reflectedAt,
  }) async {
    final reflectionDigest = _digest(reflection);
    final seenDescriptions = <String>{};
    final extracted = <ExtractedAction>[];

    for (final statement in _reflectionStatements(reflection)) {
      final description = _cleanStatement(statement);
      final normalizedDescription = _normalize(description);
      if (normalizedDescription.isEmpty ||
          !_isFirstPersonAction(normalizedDescription) ||
          !seenDescriptions.add(normalizedDescription)) {
        continue;
      }

      final candidateId = _digest(
        'gentle_review_v1|${reflectedAt.toUtc().toIso8601String()}|'
        '$reflectionDigest|${extracted.length}|$normalizedDescription',
      );
      extracted.add(
        ExtractedAction(
          id: candidateId,
          description: description,
          normalizedDescription: normalizedDescription,
        ),
      );
    }

    return extracted;
  }

  /// Writes each accepted candidate to its deterministic, versioned key.
  /// Repeating a confirmation rewrites the same record rather than duplicating
  /// provenance after a recoverable partial write failure.
  @override
  Future<void> saveAcceptedActions({
    required String reflectionId,
    required DateTime reflectedAt,
    required Iterable<ExtractedAction> accepted,
  }) async {
    for (final candidate in accepted) {
      final candidateId = candidate.id.trim();
      final description = candidate.description.trim();
      final normalizedDescription = _normalize(description);
      if (candidateId.isEmpty || normalizedDescription.isEmpty) {
        continue;
      }

      final recordId = _actionRecordId(candidateId);
      final record = ActionRecord(
        id: recordId,
        reflectionId: reflectionId,
        description: description,
        normalizedDescription: normalizedDescription,
        reflectedAt: reflectedAt,
      );
      await _vault.storeEncrypted(
        '$_actionKeyPrefix$recordId',
        record.toJson(),
      );
    }
  }

  /// Evaluates only versioned records that remain readable in encrypted local
  /// storage at [evaluatedAt]. Hidden observations are omitted from the
  /// display projection, while their source records remain untouched.
  @override
  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  }) async {
    final records = await _loadActionRecords();
    final hiddenIds = await loadHiddenPatternIds();
    final windowStart = evaluatedAt.subtract(_patternWindow);
    final grouped = <String, List<ActionRecord>>{};

    for (final record in records) {
      final normalizedDescription = _normalize(record.description);
      if (normalizedDescription.isEmpty ||
          record.reflectedAt.isBefore(windowStart) ||
          record.reflectedAt.isAfter(evaluatedAt)) {
        continue;
      }
      grouped.putIfAbsent(normalizedDescription, () => []).add(record);
    }

    final patterns = <GentlePattern>[];
    for (final entry in grouped.entries) {
      final sourceRecords = entry.value
        ..sort(_compareRecordsByNewestSourceAction);
      if (sourceRecords.length < _qualificationCount) {
        continue;
      }

      final patternId = _patternId(entry.key);
      if (hiddenIds.contains(patternId)) {
        continue;
      }

      patterns.add(
        GentlePattern(
          id: patternId,
          sourceActionRecordIds: sourceRecords
              .map((record) => record.id)
              .toList(growable: false),
          firstObservedAt: sourceRecords.last.reflectedAt,
          lastObservedAt: sourceRecords.first.reflectedAt,
          observationKey: _observationKey,
        ),
      );
    }

    patterns.sort((left, right) {
      final newestComparison = right.lastObservedAt.compareTo(
        left.lastObservedAt,
      );
      return newestComparison != 0
          ? newestComparison
          : left.id.compareTo(right.id);
    });
    return patterns;
  }

  /// Deletes readable action records that originated from [reflectionId].
  @override
  Future<void> removeActionsForReflection(String reflectionId) async {
    final keys = await _vault.getAllKeys();
    for (final key in keys.where((key) => key.startsWith(_actionKeyPrefix))) {
      final record = await _readActionRecord(key);
      if (record?.reflectionId == reflectionId) {
        await _vault.delete(key);
      }
    }
  }

  @override
  Future<void> hidePattern(String patternId) async {
    final opaqueId = patternId.trim();
    if (opaqueId.isEmpty) {
      return;
    }
    final state = HiddenPatternState(patternId: opaqueId, hiddenAt: _clock());
    await _vault.storeEncrypted(
      '$_hiddenPatternKeyPrefix$opaqueId',
      state.toJson(),
    );
  }

  @override
  Future<void> restorePattern(String patternId) async {
    final opaqueId = patternId.trim();
    if (opaqueId.isEmpty) {
      return;
    }
    await _vault.delete('$_hiddenPatternKeyPrefix$opaqueId');
  }

  @override
  Future<Set<String>> loadHiddenPatternIds() async {
    try {
      final keys = await _vault.getAllKeys();
      final hiddenIds = <String>{};
      for (final key in keys.where(
        (key) => key.startsWith(_hiddenPatternKeyPrefix),
      )) {
        final state = await _readHiddenPatternState(key);
        final keyPatternId = key.substring(_hiddenPatternKeyPrefix.length);
        if (state != null &&
            state.patternId.isNotEmpty &&
            state.patternId == keyPatternId) {
          hiddenIds.add(state.patternId);
        }
      }
      return hiddenIds;
    } catch (_) {
      return <String>{};
    }
  }

  Future<List<ActionRecord>> _loadActionRecords() async {
    try {
      final keys = await _vault.getAllKeys();
      final records = <ActionRecord>[];
      for (final key in keys.where((key) => key.startsWith(_actionKeyPrefix))) {
        final record = await _readActionRecord(key);
        if (record != null) {
          records.add(record);
        }
      }
      return records;
    } catch (_) {
      return <ActionRecord>[];
    }
  }

  Future<ActionRecord?> _readActionRecord(String key) async {
    try {
      final value = await _vault.retrieveDecrypted(key);
      if (value is! Map) {
        return null;
      }
      final json = Map<String, dynamic>.from(value);
      final record = ActionRecord.fromJson(json);
      final expectedId = key.substring(_actionKeyPrefix.length);
      if (record.id != expectedId ||
          record.reflectionId.trim().isEmpty ||
          record.description.trim().isEmpty ||
          _normalize(record.description).isEmpty) {
        return null;
      }
      return record;
    } catch (_) {
      return null;
    }
  }

  Future<HiddenPatternState?> _readHiddenPatternState(String key) async {
    try {
      final value = await _vault.retrieveDecrypted(key);
      if (value is! Map) {
        return null;
      }
      return HiddenPatternState.fromJson(Map<String, dynamic>.from(value));
    } catch (_) {
      return null;
    }
  }

  static Iterable<String> _reflectionStatements(String reflection) => reflection
      .split(RegExp(r'(?:[.!?\u061F\u06D4]+|\r?\n)+'))
      .map((statement) => statement.trim())
      .where((statement) => statement.isNotEmpty);

  static String _cleanStatement(String statement) =>
      statement.replaceFirst(RegExp(r'^\s*(?:[-*•]|\d+[.)])\s*'), '').trim();

  static bool _isFirstPersonAction(String normalizedDescription) =>
      RegExp("^(?:today\\s+)?i(?:\\s|['’])").hasMatch(normalizedDescription) ||
      normalizedDescription.startsWith('أنا ') ||
      normalizedDescription.startsWith('اني ');

  /// Locale-independent normalization for storage and grouping. Dart's
  /// `toLowerCase` does not read the device locale, which keeps IDs and groups
  /// stable across language settings.
  static String _normalize(String description) =>
      description.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  static int _compareRecordsByNewestSourceAction(
    ActionRecord left,
    ActionRecord right,
  ) {
    final timeComparison = right.reflectedAt.compareTo(left.reflectedAt);
    return timeComparison != 0 ? timeComparison : right.id.compareTo(left.id);
  }

  static String _actionRecordId(String candidateId) =>
      _digest('gentle_action_record_v1|$candidateId');

  static String _patternId(String normalizedDescription) =>
      _digest('gentle_pattern_v1|$normalizedDescription');

  static String _digest(String value) {
    final digest = sha256.convert(utf8.encode(value)).bytes;
    return base64UrlEncode(digest.sublist(0, 24)).replaceAll('=', '');
  }

  // Legacy methods are intentionally isolated from the versioned provenance
  // path. No new `action_` or `habit_` values are written while callers migrate.
  @override
  Future<List<Habit>> detectHabits() async => <Habit>[];

  @override
  Future<void> recordAction(Action action) async {}

  @override
  Future<void> updateHabitStatistics() async {}

  @override
  Future<void> removeStaleHabits() async {}

  @override
  Future<List<Action>> getAllActions() async => <Action>[];

  @override
  Future<List<Action>> getActionsByDays(int days) async => <Action>[];
}
