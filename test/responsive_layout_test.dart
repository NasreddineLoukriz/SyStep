import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/main.dart';
import 'package:systep/src/app/responsive/adaptive_screen_util.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/infrastructure/config/settings_store.dart';

const _phone = Size(390, 844);
const _tablet = Size(820, 1180);
const _desktop = Size(1280, 720);
const _wideDesktop = Size(1920, 1080);

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  SettingsStore? store,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await getIt.reset();
  final repo = SettingsRepository(
    store ?? MemorySettingsStore(),
    envLookup: (_) => null,
  );
  getIt.registerSingleton<SettingsRepository>(repo);
  final cubit = SettingsCubit(repo);
  addTearDown(() async {
    await cubit.close();
    await getIt.reset();
  });

  await tester.pumpWidget(
    AdaptiveScreenUtil(
      builder: (context) => BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: const MyApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('navigation adapts to the screen width', () {
    testWidgets('phone: bottom NavigationBar, 64px high, no rail',
        (tester) async {
      await _pump(tester, _phone);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.getSize(find.byType(NavigationBar)).height, 64 + 0.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet: NavigationRail (not extended), no bottom bar',
        (tester) async {
      await _pump(tester, _tablet);

      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('desktop: NavigationRail is extended', (tester) async {
      await _pump(tester, _desktop);

      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('breakpoint is exactly 768', (tester) async {
      await _pump(tester, const Size(767, 900));
      expect(find.byType(NavigationBar), findsOneWidget);

      await _pump(tester, const Size(768, 900));
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('resizing the window switches the layout live',
        (tester) async {
      await _pump(tester, _phone);
      expect(find.byType(NavigationBar), findsOneWidget);

      tester.view.physicalSize = _desktop;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      tester.view.physicalSize = _phone;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a destination keeps the other tabs alive',
        (tester) async {
      await _pump(tester, _phone);
      await tester.enterText(find.byType(TextField), 'مرحبا');
      await _openTab(tester, 'أنماط');
      expect(find.text('أنماطك اللطيفة 👣'), findsOneWidget);

      await _openTab(tester, 'مساء');
      // The typed text survived the tab switch (IndexedStack keeps state).
      expect(find.text('مرحبا'), findsOneWidget);
    });
  });

  group('content width', () {
    testWidgets('page content is limited to 820px on wide screens',
        (tester) async {
      await _pump(tester, _wideDesktop);

      final box = tester.getSize(find.byType(IndexedStack).first);
      expect(box.width, lessThanOrEqualTo(AppBreakpoints.maxContentWidth));
    });

    testWidgets('page content is centered in the free area', (tester) async {
      await _pump(tester, _wideDesktop);

      final rail = tester.getRect(find.byType(NavigationRail));
      final content = tester.getRect(find.byType(IndexedStack).first);
      final free = Rect.fromLTRB(
        // In RTL the rail is on the right, so the free area is on the left.
        rail.left < 100 ? rail.right : 0,
        0,
        rail.left < 100 ? 1920 : rail.left,
        1080,
      );
      expect((content.center.dx - free.center.dx).abs(), lessThan(2));
    });
  });

  group('ScreenUtil does not inflate sizes', () {
    test('designSizeFor follows the window on wide screens only', () {
      expect(
        AdaptiveScreenUtil.designSizeFor(const Size(390, 844)),
        AdaptiveScreenUtil.phoneDesignSize,
      );
      expect(
        AdaptiveScreenUtil.designSizeFor(const Size(1920, 1080)),
        const Size(1920, 1080),
      );
    });

    testWidgets('scale factors are 1.0 on desktop', (tester) async {
      await _pump(tester, _wideDesktop);

      expect(ScreenUtil().scaleText, closeTo(1.0, 0.001));
      expect(ScreenUtil().scaleWidth, closeTo(1.0, 0.001));
      expect(16.sp, closeTo(16, 0.01));
      expect(100.w, closeTo(100, 0.01));
    });

    testWidgets('phone still scales to the screen width', (tester) async {
      await _pump(tester, _phone);

      expect(ScreenUtil().scaleWidth, closeTo(390 / 375, 0.001));
    });
  });

  group('evening tab', () {
    testWidgets('quick examples are chips in a Wrap, not tall buttons',
        (tester) async {
      await _pump(tester, _phone);

      expect(find.byType(ActionChip), findsNWidgets(5));
      expect(find.byType(Wrap), findsWidgets);
      expect(find.byType(ElevatedButton), findsNothing);
      // Chips are compact (a Material chip is about 32-48px high).
      expect(
        tester.getSize(find.byType(ActionChip).first).height,
        lessThan(60),
      );
    });

    testWidgets('input bar is pinned at the bottom of the content',
        (tester) async {
      await _pump(tester, _phone);

      final input = tester.getRect(find.byType(TextField));
      final bar = tester.getRect(find.byType(NavigationBar));
      expect(input.bottom, lessThanOrEqualTo(bar.top));
      expect(bar.top - input.bottom, lessThan(40));
    });

    testWidgets('send is disabled until text is typed', (tester) async {
      await _pump(tester, _phone);

      IconButton send() => tester.widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.send_rounded),
              matching: find.byType(IconButton),
            ),
          );
      expect(send().onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'شربت ماء');
      await tester.pump();
      expect(send().onPressed, isNotNull);
    });

    testWidgets('input row mirrors in RTL and LTR', (tester) async {
      final store = MemorySettingsStore();
      await _pump(tester, _phone, store: store);

      // Arabic (RTL): the mic is on the right of the field, send on the left.
      final mic = tester.getCenter(find.byIcon(Icons.mic_rounded));
      final field = tester.getCenter(find.byType(TextField));
      final send = tester.getCenter(find.byIcon(Icons.send_rounded));
      expect(mic.dx, greaterThan(field.dx));
      expect(send.dx, lessThan(field.dx));

      await tester.tap(find.byTooltip('تبديل اللغة (EN)'));
      await tester.pumpAndSettle();

      // English (LTR): mirrored.
      final mic2 = tester.getCenter(find.byIcon(Icons.mic_rounded));
      final field2 = tester.getCenter(find.byType(TextField));
      final send2 = tester.getCenter(find.byIcon(Icons.send_rounded));
      expect(mic2.dx, lessThan(field2.dx));
      expect(send2.dx, greaterThan(field2.dx));
    });
  });

  group('gentle patterns journal', () {
    testWidgets('phone: shows a calm journal header and pattern cards',
        (tester) async {
      await _pump(tester, _phone);
      await _openTab(tester, 'أنماط');

      expect(find.text('أنماطك اللطيفة 👣'), findsOneWidget);
      expect(find.textContaining('لحظات لطيفة لاحظناها'), findsOneWidget);
      expect(find.byType(Card), findsAtLeastNWidgets(2));
    });

    testWidgets('desktop: journal remains one calm reading column',
        (tester) async {
      await _pump(tester, _desktop);
      await _openTab(tester, 'أنماط');

      final cards = find.byType(Card);
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      expect((first.left - second.left).abs(), lessThan(2));
      expect(second.top, greaterThan(first.bottom - 1));
    });

    testWidgets('sort controls stay behind one compact action button',
        (tester) async {
      await _pump(tester, _phone);
      await _openTab(tester, 'أنماط');

      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
      expect(find.byType(FilterChip), findsNothing);
    });
  });

  group('no layout exceptions at any size', () {
    const sizes = [
      Size(320, 568),
      Size(360, 640),
      Size(412, 915),
      Size(600, 900),
      Size(767, 1024),
      Size(768, 1024),
      Size(1024, 600),
      Size(1280, 720),
      Size(1920, 1080),
    ];

    for (final size in sizes) {
      testWidgets('all tabs build cleanly at $size (ar)', (tester) async {
        await _pump(tester, size);
        for (final tab in ['مساء', 'أنماط', 'خصوصية']) {
          await _openTab(tester, tab);
          expect(tester.takeException(), isNull, reason: '$tab @ $size');
        }
      });
    }

    testWidgets('all tabs build cleanly in English too', (tester) async {
      await _pump(tester, _phone);
      await tester.tap(find.byTooltip('تبديل اللغة (EN)'));
      await tester.pumpAndSettle();
      for (final tab in ['Evening', 'Patterns', 'Privacy']) {
        await _openTab(tester, tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
    });

    testWidgets('dark theme builds cleanly on desktop', (tester) async {
      await _pump(tester, _desktop);
      await tester.tap(find.byTooltip('الوضع الليلي'));
      await tester.pumpAndSettle();
      for (final tab in ['مساء', 'أنماط', 'خصوصية']) {
        await _openTab(tester, tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  });
}
