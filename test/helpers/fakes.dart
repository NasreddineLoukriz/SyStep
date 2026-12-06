import 'dart:convert';
import 'dart:typed_data';

import 'package:systep/src/core/domain/entities/action.dart';
import 'package:systep/src/core/domain/entities/dialogue_message.dart';
import 'package:systep/src/core/domain/entities/dialogue_session.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/domain/entities/habit.dart';
import 'package:systep/src/core/domain/ports/dialogue_engine_port.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';

/// A recorded encrypted-storage write, including writes that deliberately fail.
class EncryptedStorageWrite {
  const EncryptedStorageWrite({
    required this.attempt,
    required this.key,
    required this.value,
    required this.failed,
  });

  final int attempt;
  final String key;
  final dynamic value;
  final bool failed;
}

/// In-memory [EncryptedStoragePort]. Stores JSON as base64 so tests can check
/// encrypted-byte access without relying on real encryption.
///
/// The fake records all writes, including configured failures. [retainedValues]
/// mirrors only successfully retained decrypted values, so property tests can
/// distinguish attempted writes from action records that actually remain.
class MemoryEncryptedStorage implements EncryptedStoragePort {
  static const hiddenPatternKeyPrefix = 'gentle_pattern_hidden_v1_';

  final Map<String, String> data = {};
  final Map<String, dynamic> retainedValues = {};
  final List<EncryptedStorageWrite> writeAttempts = [];
  final List<String> encryptedKeys = [];
  final List<String> retrievedKeys = [];
  final List<String> deletedKeys = [];

  /// When true, every write throws (simulates a broken or offline vault).
  bool failWrites = false;

  /// Individual one-based write attempts configured to fail.
  final Set<int> failingWriteAttempts = <int>{};

  /// Storage keys configured to fail whenever a write is attempted.
  final Set<String> failingWriteKeys = <String>{};

  /// Error used for configured write failures.
  Object writeFailure = StateError('storage offline');

  /// When true, deletion throws (simulates an unavailable encrypted vault).
  bool failDeletes = false;

  /// IDs whose encrypted hidden-pattern state is retained by this fake.
  Set<String> get hiddenPatternIds => retainedValues.keys
      .where((key) => key.startsWith(hiddenPatternKeyPrefix))
      .map((key) => key.substring(hiddenPatternKeyPrefix.length))
      .toSet();

  @override
  Future<void> initialize({Map<String, dynamic>? options}) async {}

  @override
  Future<void> storeEncrypted(String key, dynamic value) async {
    final attempt = writeAttempts.length + 1;
    final failed =
        failWrites ||
        failingWriteAttempts.contains(attempt) ||
        failingWriteKeys.contains(key);
    encryptedKeys.add(key);
    writeAttempts.add(
      EncryptedStorageWrite(
        attempt: attempt,
        key: key,
        value: value,
        failed: failed,
      ),
    );
    if (failed) throw writeFailure;

    final encodedValue = jsonEncode(value);
    data[key] = base64Encode(utf8.encode(encodedValue));
    retainedValues[key] = jsonDecode(encodedValue);
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
    retrievedKeys.add(key);
    final stored = data[key];
    if (stored == null) return null;
    return jsonDecode(utf8.decode(base64Decode(stored)));
  }

  @override
  Future<Uint8List> getEncryptedBytes(String key) async =>
      Uint8List.fromList(utf8.encode(data[key] ?? ''));

  @override
  Future<void> storeMasterKey(String key) async {}

  @override
  Future<String?> getMasterKey() async => null;

  @override
  Future<List<String>> getAllKeys() async => data.keys.toList();

  @override
  Future<void> delete(String key) async {
    deletedKeys.add(key);
    if (failDeletes) throw StateError('storage offline');
    data.remove(key);
    retainedValues.remove(key);
  }

  @override
  Future<bool> exists(String key) async => data.containsKey(key);

  @override
  Future<void> clear() async {
    data.clear();
    retainedValues.clear();
  }
}

/// Arguments recorded for one local extraction request.
class HabitExtractionCall {
  const HabitExtractionCall({
    required this.reflection,
    required this.reflectedAt,
  });

  final String reflection;
  final DateTime reflectedAt;
}

/// Arguments recorded for one accepted-action persistence request.
class SaveAcceptedActionsCall {
  const SaveAcceptedActionsCall({
    required this.reflectionId,
    required this.reflectedAt,
    required this.accepted,
  });

  final String reflectionId;
  final DateTime reflectedAt;
  final List<ExtractedAction> accepted;
}

/// Configurable [HabitDetectionPort] for action-review and pattern properties.
///
/// It records every feature-boundary call and can fail a selected save attempt.
/// Patterns are filtered by [hiddenPatternIds] by default, which supports
/// visibility round-trip properties without exposing encrypted storage to a
/// feature test.
class FakeHabitDetectionPort extends HabitDetectionPort {
  FakeHabitDetectionPort({
    Iterable<ExtractedAction> extractedActions = const <ExtractedAction>[],
    Iterable<GentlePattern> gentlePatterns = const <GentlePattern>[],
    Iterable<String> hiddenPatternIds = const <String>[],
    this.filterHiddenPatterns = true,
  }) : extractedActions = List<ExtractedAction>.from(extractedActions),
       gentlePatterns = List<GentlePattern>.from(gentlePatterns),
       hiddenPatternIds = Set<String>.from(hiddenPatternIds);

  List<ExtractedAction> extractedActions;
  List<GentlePattern> gentlePatterns;
  final Set<String> hiddenPatternIds;
  final List<String> portCalls = <String>[];
  final List<HabitExtractionCall> extractionCalls = <HabitExtractionCall>[];
  final List<SaveAcceptedActionsCall> saveAcceptedActionsCalls =
      <SaveAcceptedActionsCall>[];
  final List<DateTime> patternEvaluationTimes = <DateTime>[];
  final List<String> removedReflectionIds = <String>[];
  final List<String> hiddenPatternRequests = <String>[];
  final List<String> restoredPatternRequests = <String>[];

  /// One-based persistence calls that should fail after recording their input.
  final Set<int> failingSaveAttempts = <int>{};
  Object saveFailure = StateError('habit storage unavailable');
  Object? extractActionsError;
  Object? detectPatternsError;
  Object? hidePatternError;
  Object? restorePatternError;
  Object? loadHiddenPatternIdsError;
  bool filterHiddenPatterns;

  @override
  Future<List<ExtractedAction>> extractActions({
    required String reflection,
    required DateTime reflectedAt,
  }) async {
    portCalls.add('extractActions');
    extractionCalls.add(
      HabitExtractionCall(reflection: reflection, reflectedAt: reflectedAt),
    );
    if (extractActionsError != null) throw extractActionsError!;
    return List<ExtractedAction>.unmodifiable(extractedActions);
  }

  @override
  Future<void> saveAcceptedActions({
    required String reflectionId,
    required DateTime reflectedAt,
    required Iterable<ExtractedAction> accepted,
  }) async {
    portCalls.add('saveAcceptedActions');
    saveAcceptedActionsCalls.add(
      SaveAcceptedActionsCall(
        reflectionId: reflectionId,
        reflectedAt: reflectedAt,
        accepted: List<ExtractedAction>.unmodifiable(accepted.toList()),
      ),
    );
    if (failingSaveAttempts.contains(saveAcceptedActionsCalls.length)) {
      throw saveFailure;
    }
  }

  @override
  Future<List<GentlePattern>> detectGentlePatterns({
    required DateTime evaluatedAt,
  }) async {
    portCalls.add('detectGentlePatterns');
    patternEvaluationTimes.add(evaluatedAt);
    if (detectPatternsError != null) throw detectPatternsError!;
    final patterns = filterHiddenPatterns
        ? gentlePatterns.where((pattern) => !hiddenPatternIds.contains(pattern.id))
        : gentlePatterns;
    return List<GentlePattern>.unmodifiable(patterns);
  }

  @override
  Future<void> removeActionsForReflection(String reflectionId) async {
    portCalls.add('removeActionsForReflection');
    removedReflectionIds.add(reflectionId);
  }

  @override
  Future<void> hidePattern(String patternId) async {
    portCalls.add('hidePattern');
    hiddenPatternRequests.add(patternId);
    if (hidePatternError != null) throw hidePatternError!;
    hiddenPatternIds.add(patternId);
  }

  @override
  Future<void> restorePattern(String patternId) async {
    portCalls.add('restorePattern');
    restoredPatternRequests.add(patternId);
    if (restorePatternError != null) throw restorePatternError!;
    hiddenPatternIds.remove(patternId);
  }

  @override
  Future<Set<String>> loadHiddenPatternIds() async {
    portCalls.add('loadHiddenPatternIds');
    if (loadHiddenPatternIdsError != null) throw loadHiddenPatternIdsError!;
    return Set<String>.unmodifiable(hiddenPatternIds);
  }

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

/// Records what it receives and replies with a fixed text.
class RecordingEngine implements DialogueEnginePort {
  RecordingEngine({
    this.replyText = 'reply',
    this.error,
    this.onCall,
    this.metadata,
  });

  final String replyText;
  final Object? error;
  final void Function()? onCall;
  final Map<String, dynamic>? metadata;

  final List<String> receivedMessages = [];
  final List<List<DialogueMessage>> receivedHistories = [];

  @override
  Future<DialogueMessage> generateResponse(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  ) async {
    onCall?.call();
    receivedMessages.add(userMessage);
    receivedHistories.add(conversationHistory);
    if (error != null) throw error!;
    return DialogueMessage(
      id: 'r${receivedMessages.length}',
      role: 'assistant',
      content: replyText,
      timestamp: DateTime(2026),
      metadata: metadata,
    );
  }

  @override
  Future<void> saveDialogue(DialogueSession session) async =>
      throw UnimplementedError();

  @override
  Future<List<DialogueSession>> getDialogues({int limit = 50}) async =>
      throw UnimplementedError();

  @override
  Future<DialogueSession?> getDialogue(String sessionId) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteDialogue(String sessionId) async =>
      throw UnimplementedError();
}
