import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/domain/entities/gentle_pattern.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';
import 'package:systep/src/features/habits/presentation/screens/steps_tab_screen.dart';

import '../../helpers/fakes.dart';

Widget _app({
  required GentlePatternsCubit cubit,
  Locale locale = const Locale('en'),
}) => ScreenUtilInit(
  designSize: const Size(375, 812),
  builder: (context, _) => MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    theme: buildLightTheme(),
    home: StepsTabScreen(cubit: cubit),
  ),
);

GentlePattern _pattern({String id = 'pattern-1'}) => GentlePattern(
  id: id,
  sourceActionRecordIds: const ['record-1', 'record-2', 'record-3'],
  firstObservedAt: DateTime.utc(2026, 3, 10),
  lastObservedAt: DateTime.utc(2026, 3, 15),
  observationKey: 'gentlePatternObservation',
);

void main() {
  final evaluatedAt = DateTime.utc(2026, 3, 15, 20, 30);

  GentlePatternsCubit cubitFor(FakeHabitDetectionPort port) =>
      GentlePatternsCubit(habitDetection: port, clock: () => evaluatedAt);

  testWidgets('shows the calm empty state without a production sample card', (
    tester,
  ) async {
    final port = FakeHabitDetectionPort();
    final cubit = cubitFor(port);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text('Nothing to notice yet'), findsOneWidget);
    expect(
      find.text('When you keep an action, it can appear here.'),
      findsOneWidget,
    );
    expect(find.text('Caring for your body'), findsNothing);
    expect(find.text('Making room for warmth'), findsNothing);
    expect(find.text('Making a quiet moment'), findsNothing);
  });

  testWidgets('hides an observation and restores it from the local control', (
    tester,
  ) async {
    final port = FakeHabitDetectionPort(gentlePatterns: [_pattern()]);
    final cubit = cubitFor(port);
    addTearDown(cubit.close);

    await tester.pumpWidget(_app(cubit: cubit));
    await tester.pumpAndSettle();

    const observation = 'You make room for a small act of care.';
    expect(find.text(observation), findsOneWidget);

    await tester.tap(find.text('Hide this observation'));
    await tester.pumpAndSettle();

    expect(port.hiddenPatternRequests, ['pattern-1']);
    expect(find.text(observation), findsNothing);
    expect(find.text('You hid this observation.'), findsOneWidget);

    await tester.tap(find.text('Show it again'));
    await tester.pumpAndSettle();

    expect(port.restoredPatternRequests, ['pattern-1']);
    expect(find.text(observation), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      '${locale.languageCode} observation copy has no visible counts or productivity terms',
      (tester) async {
        final port = FakeHabitDetectionPort(gentlePatterns: [_pattern()]);
        final cubit = cubitFor(port);
        addTearDown(cubit.close);

        await tester.pumpWidget(_app(cubit: cubit, locale: locale));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(StepsTabScreen));
        final observation = AppLocalizations.of(
          context,
        ).text('patterns.gentlePatternObservation');
        expect(find.text(observation), findsOneWidget);
        expect(observation, isNot(contains(RegExp(r'[0-9٠-٩]'))));
        expect(
          observation,
          isNot(
            contains(
              RegExp(
                r'score|streak|level|percentage|target|goal|progress|count|times|درجة|سلسلة|مستوى|نسبة|هدف|تقدم|عدد|مرة|مرات',
                caseSensitive: false,
              ),
            ),
          ),
        );
      },
    );
  }
}
