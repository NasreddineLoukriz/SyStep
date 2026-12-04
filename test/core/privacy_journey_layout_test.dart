import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/core/widgets/privacy_journey_column.dart';

Widget _app(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        ),
      ),
    );

PrivacyJourneyColumn _journey() => const PrivacyJourneyColumn(
      originalText: 'رسالة أصلية محلية',
      redactedText: 'رسالة [PERSON_1] محجوبة',
      encryptedText: 'ciphertext-example',
      encryptionLabel: 'تخزين محلي',
    );

void main() {
  testWidgets('phone stacks the three privacy stages vertically', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_journey()));
    await tester.pumpAndSettle();

    final cards = find.byType(Card);
    expect(cards, findsNWidgets(3));
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    final third = tester.getRect(cards.at(2));
    expect(second.top, greaterThan(first.bottom - 1));
    expect(third.top, greaterThan(second.bottom - 1));
  });

  testWidgets('wide layouts place privacy stages side by side', (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_journey()));
    await tester.pumpAndSettle();

    final cards = find.byType(Card);
    expect(cards, findsNWidgets(3));
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    final third = tester.getRect(cards.at(2));
    expect((first.top - second.top).abs(), lessThan(2));
    expect((second.top - third.top).abs(), lessThan(2));
    expect(first.left, greaterThan(second.left)); // RTL
    expect(second.left, greaterThan(third.left));
  });
}
