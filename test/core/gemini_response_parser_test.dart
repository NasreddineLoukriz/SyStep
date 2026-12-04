import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/infrastructure/adapters/gemini_dialogue_adapter.dart';

void main() {
  group('parseGeminiResponse', () {
    test('keeps normal text unchanged without a protocol marker', () {
      final parts = parseGeminiResponse('مرحباً، أحسنت اليوم.');
      expect(parts.visibleText, 'مرحباً، أحسنت اليوم.');
      expect(parts.detectedActions, isEmpty);
    });

    test('removes DETECTED_ACTIONS marker from text shown to the user', () {
      final parts = parseGeminiResponse(
        'أحسنت في التواصل مع صديقتك.\n[DETECTED_ACTIONS] التواصل, السؤال',
      );
      expect(parts.visibleText, 'أحسنت في التواصل مع صديقتك.');
      expect(parts.visibleText, isNot(contains('[DETECTED_ACTIONS]')));
      expect(parts.detectedActions, ['التواصل', 'السؤال']);
    });

    test('supports Arabic commas, newlines and removes duplicate actions', () {
      final parts = parseGeminiResponse(
        'رد آمن\n[DETECTED_ACTIONS] الاستماع، السؤال عن الأصدقاء\nالاستماع',
      );
      expect(parts.visibleText, 'رد آمن');
      expect(parts.detectedActions, ['الاستماع', 'السؤال عن الأصدقاء']);
    });

    test('parses the evening companion sections without exposing markers', () {
      final parts = parseGeminiResponse('''
[REFLECTION]
سؤالك عن صديقتك كان لحظة اهتمام حقيقية.
[IMPACT]
الاهتمام البسيط قد يجعل شخصاً يشعر أنه ليس وحده.
[QUESTION]
كيف شعرت بعد أن تواصلت معها؟
[DETECTED_ACTIONS]
الاهتمام بالأصدقاء، الاستماع
''');

      expect(parts.reflection, 'سؤالك عن صديقتك كان لحظة اهتمام حقيقية.');
      expect(parts.impact, 'الاهتمام البسيط قد يجعل شخصاً يشعر أنه ليس وحده.');
      expect(parts.question, 'كيف شعرت بعد أن تواصلت معها؟');
      expect(parts.detectedActions, ['الاهتمام بالأصدقاء', 'الاستماع']);
      expect(parts.visibleText, isNot(contains('[REFLECTION]')));
      expect(parts.visibleText, isNot(contains('[DETECTED_ACTIONS]')));
      expect(parts.hasCompanionSections, isTrue);
    });

    test('does not display a response that only contains the protocol marker', () {
      final parts = parseGeminiResponse('[DETECTED_ACTIONS] الاستماع');
      expect(parts.visibleText, isEmpty);
      expect(parts.detectedActions, ['الاستماع']);
    });
  });
}
