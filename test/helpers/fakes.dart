import 'dart:convert';
import 'dart:typed_data';

import 'package:systep/src/core/domain/entities/dialogue_message.dart';
import 'package:systep/src/core/domain/entities/dialogue_session.dart';
import 'package:systep/src/core/domain/ports/dialogue_engine_port.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';

/// In-memory [EncryptedStoragePort]. Stores the JSON as base64 so tests can
/// also check what "encrypted bytes" look like. Not real encryption.
class MemoryEncryptedStorage implements EncryptedStoragePort {
  final Map<String, String> data = {};

  /// When true, every write throws (simulates a broken or offline vault).
  bool failWrites = false;

  @override
  Future<void> initialize({Map<String, dynamic>? options}) async {}

  @override
  Future<void> storeEncrypted(String key, dynamic value) async {
    if (failWrites) throw StateError('storage offline');
    data[key] = base64Encode(utf8.encode(jsonEncode(value)));
  }

  @override
  Future<dynamic> retrieveDecrypted(String key) async {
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
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<bool> exists(String key) async => data.containsKey(key);

  @override
  Future<void> clear() async => data.clear();
}

/// Records what it receives and replies with a fixed text.
class RecordingEngine implements DialogueEnginePort {
  RecordingEngine({this.replyText = 'reply', this.error, this.onCall, this.metadata});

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
