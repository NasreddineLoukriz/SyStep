import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:systep/src/core/domain/entities/dialogue_session.dart';
import 'package:systep/src/core/domain/exceptions/sysstep_exception.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';

part 'dialogue_cubit.freezed.dart';
part 'dialogue_state.dart';

class DialogueCubit extends Cubit<DialogueState> {
  DialogueCubit({required EncryptedStoragePort encryptedStorage})
      : _encryptedStorage = encryptedStorage,
        super(const DialogueState.initial());

  final EncryptedStoragePort _encryptedStorage;

  /// Load all dialogue sessions
  Future<void> loadSessions() async {
    try {
      emit(const DialogueState.loading());
      
      final keys = await _encryptedStorage.getAllKeys();
      final sessions = <DialogueSession>[];
      
      for (final key in keys) {
        try {
          final data = await _encryptedStorage.retrieveDecrypted(key);
          if (data != null && data is Map<String, dynamic>) {
            sessions.add(DialogueSession.fromJson(data));
          }
        } catch (e) {
          debugPrint('Error loading session $key: $e');
        }
      }
      
      emit(DialogueState.loaded(sessions));
    } catch (e) {
      emit(DialogueState.error(e.toString()));
    }
  }

  /// Create new dialogue session
  Future<void> createSession(String initialMessage) async {
    try {
      emit(const DialogueState.loading());
      
      final session = DialogueSession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        messages: [],
        createdAt: DateTime.now(),
        redactionMaps: [],
      );
      
      emit(DialogueState.sessionCreated(session));
    } on VaultException catch (e) {
      emit(DialogueState.error('Storage error: ${e.message}'));
    }
  }

  /// Add message to session
  Future<void> addMessageToSession({
    required String sessionId,
    required String userMessage,
    required String redactedMessage,
  }) async {
    try {
      // Get current session
      final data = await _encryptedStorage.retrieveDecrypted(sessionId);
      if (data == null || data is! Map<String, dynamic>) {
        emit(const DialogueState.error('Session not found'));
        return;
      }

      final session = DialogueSession.fromJson(data);
      
      emit(DialogueState.messageAdded(session));
    } catch (e) {
      emit(DialogueState.error(e.toString()));
    }
  }
}
