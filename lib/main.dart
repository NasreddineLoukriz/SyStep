import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/app/boot/app_bootstrap.dart';
import 'package:systep/src/app/responsive/adaptive_screen_util.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/localization/index.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // .env is optional and no longer bundled as an asset; runtime settings are
  // the primary source. isOptional keeps dotenv initialized even if absent.
  try {
    await dotenv.load(fileName: '.env', isOptional: true);
  } catch (e) {
    debugPrint('⚠ dotenv not loaded (optional): $e');
  }

  await initializeHive();
  await setupServiceLocator(useLocalFallback: false);
  await ScreenUtil.ensureScreenSize();

  runApp(
    AdaptiveScreenUtil(
      builder: (context) => BlocProvider<SettingsCubit>.value(
        value: getIt<SettingsCubit>(),
        child: const MyApp(),
      ),
    ),
  );
}

/// Requires a [SettingsCubit] above it in the tree (see [main]).
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, AppSettings>(
      builder: (context, settings) => MaterialApp(
        title: 'SyStep',
        theme: buildLightTheme(profile: settings.colorProfile),
        darkTheme: buildDarkTheme(profile: settings.colorProfile),
        themeMode: settings.themeMode,
        locale: Locale(settings.languageCode),
        supportedLocales: const [
          Locale('ar'),
          Locale('en'),
        ],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const AppBootstrap(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
