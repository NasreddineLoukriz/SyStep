import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/ports/dialogue_engine_port.dart';
import '../../domain/entities/dialogue_message.dart';
import '../../domain/entities/dialogue_session.dart';

/// LocalDialogueEngine provides the micro-impact reframing dialogue
/// without external API dependencies (default mode)
class LocalDialogueEngine implements DialogueEnginePort {
  Box<dynamic>? _dialogueBox;

  LocalDialogueEngine({this.languageCode = 'ar'});

  final String languageCode;

  bool get _isEnglish => languageCode == 'en';

  Future<Box<dynamic>> _box() async {
    final existing = _dialogueBox;
    if (existing != null) return existing;
    final box = Hive.isBoxOpen('dialogues')
        ? Hive.box<dynamic>('dialogues')
        : await Hive.openBox<dynamic>('dialogues');
    _dialogueBox = box;
    return box;
  }

  @override
  Future<DialogueMessage> generateResponse(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  ) async {
    final response = _generateEmpathetic(userMessage, conversationHistory);

    return DialogueMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'assistant',
      content: response,
      timestamp: DateTime.now(),
    );
  }

  /// Generate empathetic response with micro-impact reframing
  String _generateEmpathetic(
    String userMessage,
    List<DialogueMessage> conversationHistory,
  ) {
    final lower = userMessage.toLowerCase();

    // Negation patterns - when user says they did nothing
    if (lower.contains('didn\'t do') ||
        lower.contains('لم أفعل') ||
        lower.contains('ما فعلت') ||
        lower.contains('nothing') ||
        lower.contains('لا شيء')) {
      return _responseSet('negation');
    }

    // Depression/sadness patterns
    if (lower.contains('sad') ||
        lower.contains('depressed') ||
        lower.contains('حزين') ||
        lower.contains('مكتئب') ||
        lower.contains('اكتئاب')) {
      return _responseSet('depression');
    }

    // Frustration patterns
    if (lower.contains('frustrated') ||
        lower.contains('fed up') ||
        lower.contains('محبط') ||
        lower.contains('سئمت') ||
        lower.contains('مجهد')) {
      return _responseSet('frustration');
    }

    // Positive actions - help extract impact
    if (lower.contains('hug') ||
        lower.contains('helped') ||
        lower.contains('listen') ||
        lower.contains('pray') ||
        lower.contains('smile') ||
        lower.contains('embrace') ||
        lower.contains('دعم') ||
        lower.contains('استمع')) {
      return _responseSet('positive_action');
    }

    // General reflection
    return _responseSet('general_reflection');
  }

  /// Response templates with empathy and micro-impact framing
  String _responseSet(String category) {
    final responses = {
      'negation': [
        'أنا متأكد أنك فعلت أكثر مما تظن... دعني أساعدك تتذكر 🤔',
        'الأفعال الصغيرة قد تكون الأكثر أهمية. ماذا كنت تفعل اليوم؟',
        'أحياناً لا نرى قيمة ما نفعله... حتى الصغير منه مهم جداً ✨',
        'قد يكون يومك أكثر إنجازاً مما تشعر. تحدث معي عن يومك 💙',
      ],
      'depression': [
        'أشعر أن روحك حزينة اليوم... لكن أنت هنا، وهذا بحد ذاته فعل شجاع 💙',
        'الحزن جزء من الحياة. ربما نجد معاً الأشياء الصغيرة التي تستحق الشكر...',
        'أنت لست وحدك في هذا الشعور. دعنا نركز على خطوة صغيرة واحدة اليوم 🌱',
        'أعرف أن الأمور صعبة. لكن وجودك هنا يعني أنك تريد تحسين الأمور 🙏',
      ],
      'frustration': [
        'أشعر بإحباطك... لكن كل محاولة منك تحسب. حتى المحاولات البسيطة مهمة جداً ⭐',
        'الإحباط يخبرنا أننا نهتم. هذا دليل على أنك تريد الأفضل ❤️',
        'دعنا نكسر اليوم لأجزاء صغيرة... ماذا حدث بعد كل شيء؟',
        'أنت أقوى مما تشعر الآن. دعني أساعدك ترى ذلك 💪',
      ],
      'positive_action': [
        'وا! هذا فعل جميل جداً 🌟 يخبرني عن أثره عليك وعلى من حولك',
        'عندما تفعل هذا، تترك بصمة حقيقية. ماذا تشعر حينها؟',
        'هذا مثال رائع على التعاطف. ماذا دفعك لفعل هذا؟',
        'أحب هذا! الأفعال الصغيرة تغير العالم حولنا 🌍✨',
      ],
      'general_reflection': [
        'تحدث معي... ماذا حدث اليوم؟ حتى الأشياء التي تبدو عادية قد تكون مهمة 📝',
        'أنا هنا للاستماع. أخبرني عن يومك بأي تفاصيل تريدها 👂💙',
        'كل لحظة من حياتك لها قيمة. ماذا تريد أن تشاركها معي؟',
        'دعنا نستكشف معاً... ما الذي يشغل بالك الآن؟ 🤝',
      ]
    };

    final englishResponses = {
      'negation': [
        'It can be hard to notice a day while you are living it. Was there one quiet moment you can remember?',
        'You do not need a big achievement for today to matter. What was one small thing you carried through?',
      ],
      'depression': [
        'I am glad you shared that. Let us keep this moment small: what helped you get through the next hour?',
        'That sounds heavy. You do not have to solve the whole day at once. What would feel a little gentler right now?',
      ],
      'frustration': [
        'Frustration can mean something matters to you. What was the smallest part of today that felt within reach?',
        'It sounds tiring. Was there one moment when you kept going, even briefly?',
      ],
      'positive_action': [
        'That was a small act of care. What did you notice after you did it?',
        'You made room for someone or something that mattered. How did that moment feel?',
      ],
      'general_reflection': [
        'I am here with you. What is one small moment from today that stayed with you?',
        'We can take the day slowly. What happened in one ordinary moment?',
      ],
    };
    final source = _isEnglish ? englishResponses : responses;
    final categoryResponses = source[category] ?? source['general_reflection']!;
    return categoryResponses[DateTime.now().millisecond % categoryResponses.length];
  }

  @override
  Future<void> saveDialogue(DialogueSession session) async {
    final box = await _box();
    await box.put(session.id, session.toJson());
  }

  @override
  Future<List<DialogueSession>> getDialogues({int limit = 50}) async {
    final box = await _box();
    final keys = box.keys.toList();
    final recentKeys = keys.take(limit).toList();

    final sessions = <DialogueSession>[];
    for (final key in recentKeys) {
      try {
        final data = box.get(key);
        if (data is Map<dynamic, dynamic>) {
          sessions.add(DialogueSession.fromJson(
            Map<String, dynamic>.from(data),
          ));
        }
      } catch (e) {
        // Silent fail on individual entries
      }
    }

    return sessions;
  }

  @override
  Future<DialogueSession?> getDialogue(String sessionId) async {
    try {
      final box = await _box();
      final data = box.get(sessionId);
      if (data is Map<dynamic, dynamic>) {
        return DialogueSession.fromJson(Map<String, dynamic>.from(data));
      }
    } catch (e) {
      // Silent fail
    }
    return null;
  }

  @override
  Future<void> deleteDialogue(String sessionId) async {
    final box = await _box();
    await box.delete(sessionId);
  }
}
