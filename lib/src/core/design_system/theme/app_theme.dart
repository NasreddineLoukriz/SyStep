import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:systep/src/core/design_system/constants/app_radius.dart';
import 'package:systep/src/core/design_system/theme/app_colors.dart';
import 'package:systep/src/core/design_system/theme/app_fonts.dart';

ThemeData buildLightTheme({
  AppColorProfile profile = AppColorProfile.standard,
}) =>
    _buildTheme(AppColors.forBrightness(Brightness.light, profile: profile));

ThemeData buildDarkTheme({
  AppColorProfile profile = AppColorProfile.standard,
}) =>
    _buildTheme(AppColors.forBrightness(Brightness.dark, profile: profile));

ThemeData _buildTheme(AppColors colors) {
  const AppRadius radius = AppRadius();
  final Brightness brightness =
      colors.scaffoldBackground.computeLuminance() > 0.5
          ? Brightness.light
          : Brightness.dark;

  final ColorScheme colorScheme = ColorScheme.fromSeed(
    seedColor: colors.primary,
    brightness: brightness,
    surface: colors.surface,
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    error: colors.error,
  );

  final ThemeData baseTheme = ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    brightness: brightness,
    fontFamily: AppFonts.parent,
    extensions: <ThemeExtension<dynamic>>[colors],
  );

  return baseTheme.copyWith(
    scaffoldBackgroundColor: colors.scaffoldBackground,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceVariant,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius.x4l),
        side: BorderSide(color: colors.divider.withValues(alpha: 0.55)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.inputFill,
      contentPadding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.xl),
        borderSide: BorderSide(color: colors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.xl),
        borderSide: BorderSide(color: colors.inputBorderFocused, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.xl),
        borderSide: BorderSide(color: colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius.xl),
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        disabledBackgroundColor: colors.disabled,
        disabledForegroundColor: colors.onDisabled,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius.xl),
        ),
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 24.w),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: colors.primary, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius.xl),
        ),
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 24.w),
      ),
    ),
    textTheme: baseTheme.textTheme.copyWith(
      displayLarge: baseTheme.textTheme.displayLarge?.copyWith(
        fontSize: 40.sp,
        height: 1.2,
        color: colors.text,
        fontWeight: FontWeight.w800,
      ),
      displayMedium: baseTheme.textTheme.displayMedium?.copyWith(
        fontSize: 34.sp,
        height: 1.2,
        color: colors.text,
        fontWeight: FontWeight.w800,
      ),
      displaySmall: baseTheme.textTheme.displaySmall?.copyWith(
        fontSize: 28.sp,
        height: 1.25,
        color: colors.text,
        fontWeight: FontWeight.w800,
      ),
      headlineLarge: baseTheme.textTheme.headlineLarge?.copyWith(
        fontSize: 26.sp,
        height: 1.25,
        color: colors.text,
        fontWeight: FontWeight.w800,
      ),
      headlineMedium: baseTheme.textTheme.headlineMedium?.copyWith(
        fontSize: 22.sp,
        height: 1.25,
        color: colors.text,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: baseTheme.textTheme.headlineSmall?.copyWith(
        fontSize: 20.sp,
        height: 1.3,
        color: colors.text,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: baseTheme.textTheme.titleLarge?.copyWith(
        fontSize: 20.sp,
        height: 1.3,
        color: colors.text,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTheme.textTheme.titleMedium?.copyWith(
        fontSize: 17.sp,
        height: 1.35,
        color: colors.text,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: baseTheme.textTheme.titleSmall?.copyWith(
        fontSize: 15.sp,
        height: 1.35,
        color: colors.text,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(
        fontSize: 18.sp,
        height: 1.35,
        color: colors.text,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(
        fontSize: 16.sp,
        height: 1.4,
        color: colors.text,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: baseTheme.textTheme.bodySmall?.copyWith(
        fontSize: 14.sp,
        height: 1.4,
        color: colors.textMuted,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: baseTheme.textTheme.labelLarge?.copyWith(
        fontSize: 14.sp,
        height: 1.35,
        color: colors.text,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: baseTheme.textTheme.labelMedium?.copyWith(
        fontSize: 13.sp,
        height: 1.35,
        color: colors.textMuted,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseTheme.textTheme.labelSmall?.copyWith(
        fontSize: 11.sp,
        height: 1.4,
        color: colors.textLight,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
