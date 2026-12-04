import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';

import '../../domain/exceptions/sysstep_exception.dart';
import '../../domain/ports/dialogue_engine_port.dart';
import '../../domain/entities/dialogue_message.dart';
import '../../domain/entities/gemini_api_status.dart';
import '../../domain/entities/dialogue_session.dart';
import 'package:hive/hive.dart';

/// Visible model response and structured actions extracted from it.
///
/// The `[DETECTED_ACTIONS]` transport marker is deliberately never included in
/// [visibleText], so internal prompt protocol does not leak into the chat UI.
@immutable
class GeminiResponseParts {
  const GeminiResponseParts({
    required this.visibleText,
    required this.reflection,
    required this.impact,
    required this.question,
    required this.detectedActions,
  });

  /// Concise warm observation shown first.
  final String reflection;

  /// The gentle human effect of the action.
  final String impact;

  /// An optional single question. Empty means no question is shown.
  final String question;

  final String visibleText;
  final List<String> detectedActions;

  bool get hasCompanionSections =>
      reflection.isNotEmpty || impact.isNotEmpty || question.isNotEmpty;
}

/// Parses the response protocol requested by SyStep's system prompt.
GeminiResponseParts parseGeminiResponse(String response) {
  const reflectionMarker = '[REFLECTION]';
  const impactMarker = '[IMPACT]';
  const questionMarker = '[QUESTION]';
  const actionsMarker = '[DETECTED_ACTIONS]';

  String section(String marker, List<String> followingMarkers) {
    final start = response.indexOf(marker);
    if (start == -1) return '';
    var end = response.length;
    for (final next in followingMarkers) {
      final index = response.indexOf(next, start + marker.length);
      if (index != -1 && index < end) end = index;
    }
    return response.substring(start + marker.length, end).trim();
  }

  final reflection = section(reflectionMarker, [impactMarker, questionMarker, actionsMarker]);
  final impact = section(impactMarker, [questionMarker, actionsMarker]);
  final question = section(questionMarker, [actionsMarker]);
  final actionPart = section(actionsMarker, const []);
  final actions = actionPart
      .split(RegExp(r'[,،\n]+'))
      .map((action) => action.trim())
      .where((action) => action.isNotEmpty && !action.startsWith('['))
      .toSet()
      .toList(growable: false);

  final hasStructured = reflection.isNotEmpty || impact.isNotEmpty || question.isNotEmpty;
  if (hasStructured) {
    return GeminiResponseParts(
      visibleText: [reflection, impact, question]
          .where((part) => part.isNotEmpty)
          .join('\n\n'),
      reflection: reflection,
      impact: impact,
      question: question,
      detectedActions: actions,
    );
  }

  // Graceful fallback for an imperfect model response: hide only protocol
  // markers and retain its plain answer.
  final firstMarker = [reflectionMarker, impactMarker, questionMarker, actionsMarker]
      .map(response.indexOf)
      .where((index) => index >= 0)
      .fold<int?>(null, (first, index) => first == null || index < first ? index : first);
  return GeminiResponseParts(
    visibleText: (firstMarker == null ? response : response.substring(0, firstMarker)).trim(),
    reflection: '',
    impact: '',
    question: '',
    detectedActions: actions,
  );
}

/// GeminiDialogueAdapter uses Google's Generative AI (Gemini) API
/// for real-world conversation generation with empathy and habit detection
class GeminiDialogueAdapter implements DialogueEnginePort {
  final String apiKey;
  late final GenerativeModel _model;
  late Box<dynamic> _dialogueBox;
  
  // Gemini 2.5 Flash is unavailable to new API users.
  static const _modelName = 'gemini-3.5-flash-lite';
  static const _boxName = 'gemini_dialogues';

  /// Builds a concise companion prompt in the language selected in Settings.
  /// The selected UI language, rather than a heuristic from the last message,
  /// decides the reply language so an English interface receives English.
  static String _systemPromptFor(String languageCode) {
    final language = languageCode == 'en' ? 'English' : 'Arabic';
    return '''You are SyStep, a gentle evening companion.

Your role is to help someone notice small moments of care, patience,
connection, or self-respect in their day. You are not a productivity coach or
therapist. Do not lecture, diagnose, overpraise, or turn a day into a score.

Privacy:
- You may receive safe tokens such as [PERSON_1] or [CONTACT_1]. Do not repeat
  tokens unless absolutely necessary. Never invent or request sensitive data.

Reply language:
- Respond exclusively in $language, the language selected in the app UI.

Keep the response concise. Return exactly this structure:
[REFLECTION]
One or two warm sentences about a small moment.
[IMPACT]
One realistic human effect, without exaggeration.
[QUESTION]
At most one optional short question. Leave empty when no question helps.
[DETECTED_ACTIONS]
One or two short actions, separated by commas.
''';
  }

  GeminiDialogueAdapter({
    required this.apiKey,
    this.languageCode = 'ar',
  }) {
    _initialize();
    _model = GenerativeModel(
      model: _modelName,
      apiKey: apiKey,
      systemInstruction: Content.system(_systemPromptFor(languageCode)),
    );
  }

  final String languageCode;

  /// Verifies that [apiKey] can reach the configured model.
  ///
  /// This sends a fixed, non-personal health-check prompt. It never sends a
  /// SyStep message, conversation history, redaction map, or secret in logs.
  static Future<GeminiApiValidation> validateApiKey(String? apiKey) async {
    final key = apiKey?.trim();
    if (key == null || key.isEmpty) {
      return const GeminiApiValidation(GeminiApiStatus.missing);
    }
    try {
      final model = GenerativeModel(model: _modelName, apiKey: key);
      final response = await model
          .generateContent([Content.text('Reply with exactly: OK.')])
          .timeout(const Duration(seconds: 20));
      if (response.text?.trim().isEmpty ?? true) {
        return const GeminiApiValidation(GeminiApiStatus.invalidOrUnavailable);
      }
      return const GeminiApiValidation(GeminiApiStatus.ready);
    } catch (_) {
      // Do not expose provider exceptions; they can contain account metadata.
      return const GeminiApiValidation(GeminiApiStatus.invalidOrUnavailable);
    }
  }

  /// Initialize Hive box for dialogue storage
  Future<void> _initialize() async {
    try {
      if (!Hive.isBoxOpen(_boxName)) {
        _dialogueBox = await Hive.openBox(_boxName);
      } else {
        _dialogueBox = Hive.box(_boxName);
      }
      debugPrint('✓ GeminiDialogueAdapter initialized');
    } catch (e) {
      debugPrint('✗ Error initializing GeminiDialogueAdapter: $e');
      rethrow;
    }
  }

  @override
  Future<DialogueMessage> generateResponse(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  ) async {
    try {
      // Build chat history from previous messages
      final chatHistory = <Content>[];
      
      for (final msg in conversationHistory) {
        // The current Gemini SDK chat API derives roles from chat history
        // entries; only the redacted content is passed here.
        chatHistory.add(Content.text(msg.content));
      }

      // Add user message
      final chat = _model.startChat(history: chatHistory);
      
      // Generate response from Gemini
      final response = await chat.sendMessage(Content.text(userMessage));
      final responseText = response.text ?? '';

      if (responseText.isEmpty) {
        throw DialogueException('Empty response from Gemini API');
      }

      final parts = parseGeminiResponse(responseText);
      if (parts.visibleText.isEmpty) {
        throw DialogueException('Gemini response had no visible text');
      }

      return DialogueMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: parts.visibleText,
        redactedContent: parts.visibleText,
        timestamp: DateTime.now(),
        metadata: {
          'detectedActions': parts.detectedActions,
          'reflection': parts.reflection,
          'impact': parts.impact,
          'question': parts.question,
          'source': 'gemini',
        },
      );
    } catch (e) {
      debugPrint('✗ Error generating response from Gemini: $e');
      throw DialogueException('Failed to generate response: $e');
    }
  }

  @override
  Future<void> saveDialogue(DialogueSession session) async {
    try {
      await _dialogueBox.put(session.id, session.toJson());
      debugPrint('✓ Dialogue saved with ID: ${session.id}');
    } catch (e) {
      throw DialogueException('Failed to save dialogue: $e');
    }
  }

  @override
  Future<List<DialogueSession>> getDialogues({int limit = 50}) async {
    try {
      final keys = _dialogueBox.keys.toList();
      final recentKeys = keys.take(limit).toList();

      final sessions = <DialogueSession>[];
      for (final key in recentKeys) {
        try {
          final data = _dialogueBox.get(key);
          if (data is Map<dynamic, dynamic>) {
            sessions.add(DialogueSession.fromJson(
              Map<String, dynamic>.from(data),
            ));
          }
        } catch (e) {
          debugPrint('Warning: Failed to load dialogue $key: $e');
        }
      }

      return sessions;
    } catch (e) {
      throw DialogueException('Failed to retrieve dialogues: $e');
    }
  }

  @override
  Future<DialogueSession?> getDialogue(String sessionId) async {
    try {
      final data = _dialogueBox.get(sessionId);
      if (data is Map<dynamic, dynamic>) {
        return DialogueSession.fromJson(Map<String, dynamic>.from(data));
      }
    } catch (e) {
      debugPrint('Warning: Failed to load dialogue $sessionId: $e');
    }
    return null;
  }

  @override
  Future<void> deleteDialogue(String sessionId) async {
    try {
      await _dialogueBox.delete(sessionId);
      debugPrint('✓ Dialogue deleted: $sessionId');
    } catch (e) {
      throw DialogueException('Failed to delete dialogue: $e');
    }
  }
}
