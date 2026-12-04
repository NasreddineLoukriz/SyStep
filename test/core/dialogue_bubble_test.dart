import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/widgets/dialogue_bubble.dart';
import 'package:systep/src/core/localization/index.dart';

void main() {
  Widget app(Widget child) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        home: Scaffold(body: child),
      ),
    );

  testWidgets('renders a structured companion reply without fallback text',
      (tester) async {
    await tester.pumpWidget(
      app(
        const DialogueBubble(
          role: 'assistant',
          message: 'fallback text',
          reflection: 'شربك للماء كان لحظة عناية بسيطة.',
          impact: 'العناية الصغيرة بالجسم قد تمنحك لحظة استقرار.',
          question: 'هل لاحظت كيف شعرت بعدها؟',
          detectedActions: ['العناية بالنفس', 'شرب الماء'],
        ),
      ),
    );

    expect(find.text('شربك للماء كان لحظة عناية بسيطة.'), findsOneWidget);
    expect(find.text('الأثر الهادئ'), findsOneWidget);
    expect(find.text('سؤال اختياري'), findsOneWidget);
    expect(find.text('العناية بالنفس'), findsOneWidget);
    expect(find.text('شرب الماء'), findsOneWidget);
    expect(find.text('fallback text'), findsNothing);
  });

  testWidgets('renders an ordinary reply when no companion sections exist',
      (tester) async {
    await tester.pumpWidget(
      app(const DialogueBubble(role: 'assistant', message: 'رد بسيط')),
    );

    expect(find.text('رد بسيط'), findsOneWidget);
    expect(find.text('الأثر الهادئ'), findsNothing);
  });

  testWidgets('labels raw user text as local only', (tester) async {
    await tester.pumpWidget(
      app(
        const DialogueBubble(
          role: 'user',
          message: 'نص محلي',
          isRedacted: true,
        ),
      ),
    );

    expect(find.text('🔒 محلياً فقط'), findsOneWidget);
  });
}
