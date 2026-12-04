import '../entities/dialogue_message.dart';
import '../entities/dialogue_session.dart';

/// Abstract port for dialogue generation
abstract class DialogueEnginePort {
  /// Generate next dialogue message
  /// Uses local heuristics by default or Gemini API if configured
  Future<DialogueMessage> generateResponse(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  );

  /// Saves a complete dialogue session
  Future<void> saveDialogue(DialogueSession session);

  /// Retrieves saved dialogues
  Future<List<DialogueSession>> getDialogues({int limit = 50});

  /// Retrieves a specific dialogue
  Future<DialogueSession?> getDialogue(String sessionId);

  /// Deletes a dialogue
  Future<void> deleteDialogue(String sessionId);
}
