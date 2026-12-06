import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/domain/entities/extracted_action.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';
import 'package:systep/src/features/habits/presentation/widgets/action_review_sheet.dart';

import '../../helpers/fakes.dart';

Widget _app({required Widget child, Locale locale = const Locale('en')}) =>
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, _) => MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: buildLightTheme(),
        home: Scaffold(body: child),
      ),
    );

void main() {
  final reflectedAt = DateTime.utc(2026, 3, 15, 20, 30);

  testWidgets('empty extraction writes nothing and does not open a review sheet', (
    tester,
  ) async {
    final port = FakeHabitDetectionPort();
    final cubit = ActionReviewCubit(habitDetection: port);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (context) => FilledButton(
            onPressed: () => ActionReviewSheet.present(
              context,
              cubit: cubit,
              reflectionId: 'reflection-1',
              reflection: 'A quiet reflection.',
              reflectedAt: reflectedAt,
            ),
            child: const Text('Open review'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();

    expect(port.extractionCalls, hasLength(1));
    expect(port.saveAcceptedActionsCalls, isEmpty);
    expect(find.text('Keep a small action?'), findsNothing);
    expect(cubit.state, const ActionReviewState.complete());
  });

  testWidgets('keeps a selected action through a save failure and retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const action = ExtractedAction(
      id: 'action-1',
      description: 'Took a quiet walk',
      normalizedDescription: 'took a quiet walk',
    );
    final port = FakeHabitDetectionPort(extractedActions: [action])
      ..failingSaveAttempts.add(1);
    final cubit = ActionReviewCubit(habitDetection: port);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (context) => FilledButton(
            onPressed: () => ActionReviewSheet.present(
              context,
              cubit: cubit,
              reflectionId: 'reflection-1',
              reflection: 'I took a quiet walk.',
              reflectedAt: reflectedAt,
            ),
            child: const Text('Open review'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();
    expect(find.text('Keep a small action?'), findsOneWidget);

    await tester.tap(find.text('Took a quiet walk'));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.text('Save what you chose'));
    await tester.pumpAndSettle();

    expect(port.saveAcceptedActionsCalls, hasLength(1));
    expect(port.saveAcceptedActionsCalls.single.accepted, [action]);
    expect(find.text('This did not save. You can try again.'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(port.saveAcceptedActionsCalls, hasLength(2));
    expect(port.saveAcceptedActionsCalls.last.accepted, [action]);
    expect(cubit.state, const ActionReviewState.complete());
  });
}
