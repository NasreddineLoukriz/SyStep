import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/main.dart';
import 'package:systep/src/app/boot/app_bootstrap.dart';
import 'package:systep/src/app/responsive/adaptive_screen_util.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/infrastructure/decima/decima_controller.dart';
import 'package:sycore_guard/sycore_guard.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/infrastructure/config/settings_store.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';

import 'helpers/app_test_dependencies.dart';
import 'helpers/fakes.dart';

Widget _app(SettingsCubit cubit) => AdaptiveScreenUtil(
  builder: (context) =>
      BlocProvider<SettingsCubit>.value(value: cubit, child: const MyApp()),
);

Future<void> pumpApp(WidgetTester tester, SettingsCubit cubit) async {
  tester.view.reset();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(_app(cubit));
  await tester.pump();
  await tester.pumpAndSettle();
}

class _FakeDecimaController implements DecimaController {
  final ValueNotifier<DecimaState> _state = ValueNotifier(
    const DecimaState(phase: DecimaPhase.disabled, supported: true),
  );

  @override
  ValueListenable<DecimaState> get state => _state;

  @override
  Classifier? get classifier => null;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setEnabled(bool enabled) async {
    _state.value = DecimaState(
      phase: enabled ? DecimaPhase.missingFiles : DecimaPhase.disabled,
      supported: true,
      message: enabled ? 'ملفات Decima غير مثبتة بعد.' : null,
    );
  }

  @override
  Future<void> downloadAndEnable() async {}

  @override
  Future<void> deleteModel() async => setEnabled(false);

  @override
  Future<void> dispose() async => _state.dispose();
}

void main() {
  late MemorySettingsStore store;
  late MemoryEncryptedStorage storage;
  late SessionRecorder recorder;
  late SettingsCubit cubit;
  late _FakeDecimaController decima;

  setUp(() async {
    await getIt.reset();
    store = MemorySettingsStore();
    final repo = SettingsRepository(store, envLookup: (_) => null);
    storage = MemoryEncryptedStorage();
    recorder = SessionRecorder(() => storage);
    getIt
      ..registerSingleton<SettingsRepository>(repo)
      ..registerSingleton<SessionRecorder>(recorder);
    registerAppFeatureDependencies(
      encryptedStorage: storage,
      recorder: recorder,
    );
    decima = _FakeDecimaController();
    getIt.registerSingleton<DecimaController>(decima);
    cubit = SettingsCubit(repo);
  });

  tearDown(() async {
    await cubit.close();
    await decima.dispose();
    await getIt.reset();
  });

  testWidgets('MyApp builds with the real localization setup', (tester) async {
    // Phone-sized window: the bottom NavigationBar is used.
    await pumpApp(tester, cubit);

    // No "No MaterialLocalizations found" or any other build exception.
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);

    final context = tester.element(find.byType(AppBootstrap));
    expect(
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations),
      isNotNull,
    );
  });

  testWidgets('AppBootstrap shows an AppBar with the three controls', (
    tester,
  ) async {
    await pumpApp(tester, cubit);

    expect(find.byType(AppBar), findsOneWidget);
    // Exactly three icon actions. Default language is Arabic, so the language
    // button offers EN.
    expect(find.byTooltip('تبديل اللغة (EN)'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNWidgets(3),
    );
  });

  testWidgets('language toggle switches locale and persists it', (
    tester,
  ) async {
    await pumpApp(tester, cubit);

    await tester.tap(find.byTooltip('تبديل اللغة (EN)'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(cubit.state.languageCode, 'en');
    expect(store.read('language_code'), 'en');
    expect(find.byTooltip('Switch language (AR)'), findsOneWidget);
    expect(find.text('Evening'), findsOneWidget);
    expect(find.text('A quiet evening 🌙'), findsOneWidget);

    await tester.tap(find.text('Patterns'));
    await tester.pumpAndSettle();
    expect(find.text('Your observations'), findsOneWidget);

    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy Shield 🛡️'), findsOneWidget);
  });

  testWidgets('theme toggle switches to dark mode and persists it', (
    tester,
  ) async {
    await pumpApp(tester, cubit);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(store.read('theme_mode'), 'dark');
    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
  });

  testWidgets('accessibility palette updates the active theme immediately', (
    tester,
  ) async {
    await pumpApp(tester, cubit);
    final context = tester.element(find.byType(AppBootstrap));
    expect(AppColors.of(context).primary, const Color(0xFF6BB3D6));

    await cubit.setColorProfile(AppColorProfile.highContrast);
    await tester.pumpAndSettle();

    expect(AppColors.of(context).primary, const Color(0xFF003C6E));
    expect(store.read('color_profile'), 'high_contrast');

    await cubit.setColorProfile(AppColorProfile.colorVisionFriendly);
    await tester.pumpAndSettle();
    expect(AppColors.of(context).primary, const Color(0xFF0072B2));
    expect(store.read('color_profile'), 'color_vision_friendly');
  });

  testWidgets(
    'Settings exposes optional Decima download and its performance note',
    (tester) async {
      await pumpApp(tester, cubit);

      await tester.tap(find.byIcon(Icons.settings_rounded));
      await tester.pumpAndSettle();

      expect(find.text('تعزيز الحجب بنموذج Decima'), findsOneWidget);
      expect(find.textContaining('945 MB'), findsOneWidget);
      expect(find.textContaining('Android وLinux فقط'), findsOneWidget);

      final decimaSwitch = find.byType(Switch).last;
      await tester.ensureVisible(decimaSwitch);
      await tester.tap(decimaSwitch);
      await tester.pumpAndSettle();

      expect(
        find.text('تنزيل النموذج وتفعيله (~182 MB)', skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets('Settings reports when no Gemini key has been entered', (
    tester,
  ) async {
    await pumpApp(tester, cubit);

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختبر مفتاح Gemini'));
    await tester.pumpAndSettle();

    expect(find.text('لم يُحفظ مفتاح بعد.'), findsWidgets);
  });

  testWidgets('settings dialog opens and rejects an invalid URL', (
    tester,
  ) async {
    await pumpApp(tester, cubit);

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('GEMINI_API_KEY'), findsOneWidget);
    expect(find.text('SYCORE_SERVER_URL'), findsOneWidget);

    final urlField = find.widgetWithText(TextFormField, 'SYCORE_SERVER_URL');
    await tester.enterText(urlField, 'not a url');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    // Validation blocks the save and keeps the dialog open.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('http://'), findsWidgets);
    expect(store.read('sycore_server_url'), isNull);
  });
}
