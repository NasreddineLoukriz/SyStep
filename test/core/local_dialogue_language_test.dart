import 'package:flutter_test/flutter_test.dart';
import 'package:systep/src/core/infrastructure/adapters/local_dialogue_engine.dart';

void main() {
  test('local dialogue engine follows English selection', () async {
    final engine = LocalDialogueEngine(languageCode: 'en');
    final reply = await engine.generateResponse('I did nothing today', const []);

    expect(reply.content, isNot(contains(RegExp(r'[\u0600-\u06FF]'))));
    expect(reply.content, isNotEmpty);
  });

  test('local dialogue engine keeps Arabic selection Arabic', () async {
    final engine = LocalDialogueEngine(languageCode: 'ar');
    final reply = await engine.generateResponse('لم أفعل شيئاً اليوم', const []);

    expect(reply.content, contains(RegExp(r'[\u0600-\u06FF]')));
  });
}
