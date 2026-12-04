import 'package:material_ui/material_ui.dart';

/// Palette selected by the user for readability and color-vision access.
enum AppColorProfile {
  standard,
  highContrast,
  colorVisionFriendly,
}

extension AppColorProfileStorage on AppColorProfile {
  String get storageName => switch (this) {
        AppColorProfile.standard => 'standard',
        AppColorProfile.highContrast => 'high_contrast',
        AppColorProfile.colorVisionFriendly => 'color_vision_friendly',
      };

  static AppColorProfile fromStorage(String value) => switch (value) {
        'high_contrast' => AppColorProfile.highContrast,
        'color_vision_friendly' => AppColorProfile.colorVisionFriendly,
        _ => AppColorProfile.standard,
      };
}

/// Semantic color tokens for SyStep.
///
/// It is a [ThemeExtension], so widgets can read the selected accessibility
/// palette with [AppColors.of] instead of reconstructing a default palette.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color scaffoldBackground;
  final Color primary;
  final Color primaryContainer;
  final Color onPrimary;
  final Color text;
  final Color textMuted;
  final Color textLight;
  final Color divider;
  final Color error;
  final Color inputFill;
  final Color inputBorder;
  final Color inputBorderFocused;
  final Color disabled;
  final Color onDisabled;

  /// Privacy/state colors. Widgets always pair these with icon and text.
  final Color redactionColor;
  final Color encryptionColor;
  final Color originalColor;
  final Color successColor;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.scaffoldBackground,
    required this.primary,
    required this.primaryContainer,
    required this.onPrimary,
    required this.text,
    required this.textMuted,
    required this.textLight,
    required this.divider,
    required this.error,
    required this.inputFill,
    required this.inputBorder,
    required this.inputBorderFocused,
    required this.disabled,
    required this.onDisabled,
    required this.redactionColor,
    required this.encryptionColor,
    required this.originalColor,
    required this.successColor,
  });

  /// Standard calm light palette.
  const AppColors.light()
      : background = const Color(0xFFF7F3EC),
        surface = const Color(0xFFF7F1E7),
        surfaceVariant = Colors.white,
        scaffoldBackground = const Color(0xFFF3EEE3),
        primary = const Color(0xFF6BB3D6),
        primaryContainer = const Color(0xFF4A90A4),
        onPrimary = Colors.white,
        text = const Color(0xFF102221),
        textMuted = const Color(0xFF455452),
        textLight = const Color(0xFF69859D),
        divider = const Color(0xFFE0E0E0),
        error = const Color(0xFFB3261E),
        inputFill = Colors.white,
        inputBorder = const Color(0xFFE0E0E0),
        inputBorderFocused = const Color(0xFF6BB3D6),
        disabled = const Color(0xFFBDBDBD),
        onDisabled = Colors.white,
        redactionColor = const Color(0xFFFFB74D),
        encryptionColor = const Color(0xFF42A5F5),
        originalColor = const Color(0xFF4CAF50),
        successColor = const Color(0xFF4CAF50);

  /// Standard calm dark palette.
  const AppColors.dark()
      : background = const Color(0xFF121212),
        surface = const Color(0xFF1E1E1E),
        surfaceVariant = const Color(0xFF272C31),
        scaffoldBackground = const Color(0xFF121212),
        primary = const Color(0xFF8BC3DD),
        primaryContainer = const Color(0xFF6BB3D6),
        onPrimary = Colors.white,
        text = const Color(0xFFECECEC),
        textMuted = const Color(0xFFD6DCE2),
        textLight = const Color(0xFFB9C5D0),
        divider = const Color(0xFF4D5660),
        error = const Color(0xFFFFB4AB),
        inputFill = const Color(0xFF272C31),
        inputBorder = const Color(0xFF4D5660),
        inputBorderFocused = const Color(0xFF8BC3DD),
        disabled = const Color(0xFF767676),
        onDisabled = Colors.white,
        redactionColor = const Color(0xFFFFB74D),
        encryptionColor = const Color(0xFF64B5F6),
        originalColor = const Color(0xFF81C784),
        successColor = const Color(0xFF81C784);

  /// Strong text/border contrast for low vision and glare.
  const AppColors.highContrastLight()
      : background = Colors.white,
        surface = Colors.white,
        surfaceVariant = const Color(0xFFF5F5F5),
        scaffoldBackground = Colors.white,
        primary = const Color(0xFF003C6E),
        primaryContainer = const Color(0xFF005A9C),
        onPrimary = Colors.white,
        text = Colors.black,
        textMuted = const Color(0xFF1E1E1E),
        textLight = const Color(0xFF424242),
        divider = Colors.black,
        error = const Color(0xFF9B0000),
        inputFill = Colors.white,
        inputBorder = Colors.black,
        inputBorderFocused = const Color(0xFF003C6E),
        disabled = const Color(0xFF757575),
        onDisabled = Colors.white,
        redactionColor = const Color(0xFF7A3E00),
        encryptionColor = const Color(0xFF003C6E),
        originalColor = const Color(0xFF005A32),
        successColor = const Color(0xFF005A32);

  const AppColors.highContrastDark()
      : background = Colors.black,
        surface = Colors.black,
        surfaceVariant = const Color(0xFF1A1A1A),
        scaffoldBackground = Colors.black,
        primary = const Color(0xFF80D8FF),
        primaryContainer = const Color(0xFF0091C5),
        onPrimary = Colors.black,
        text = Colors.white,
        textMuted = const Color(0xFFF0F0F0),
        textLight = const Color(0xFFD0D0D0),
        divider = Colors.white,
        error = const Color(0xFFFF8A80),
        inputFill = Colors.black,
        inputBorder = Colors.white,
        inputBorderFocused = const Color(0xFF80D8FF),
        disabled = const Color(0xFF9E9E9E),
        onDisabled = Colors.black,
        redactionColor = const Color(0xFFFFCC80),
        encryptionColor = const Color(0xFF80D8FF),
        originalColor = const Color(0xFFB9F6CA),
        successColor = const Color(0xFFB9F6CA);

  /// Okabe-Ito-inspired blue/orange/teal palette. These hues remain more
  /// distinguishable for common red-green color-vision differences.
  const AppColors.colorVisionLight()
      : background = const Color(0xFFFFFCF7),
        surface = Colors.white,
        surfaceVariant = const Color(0xFFF3F3F3),
        scaffoldBackground = const Color(0xFFFFFCF7),
        primary = const Color(0xFF0072B2),
        primaryContainer = const Color(0xFF005A8C),
        onPrimary = Colors.white,
        text = const Color(0xFF1A1A1A),
        textMuted = const Color(0xFF414141),
        textLight = const Color(0xFF5E5E5E),
        divider = const Color(0xFF9A9A9A),
        error = const Color(0xFFD55E00),
        inputFill = Colors.white,
        inputBorder = const Color(0xFF747474),
        inputBorderFocused = const Color(0xFF0072B2),
        disabled = const Color(0xFF9E9E9E),
        onDisabled = Colors.white,
        redactionColor = const Color(0xFFE69F00),
        encryptionColor = const Color(0xFF0072B2),
        originalColor = const Color(0xFF009E73),
        successColor = const Color(0xFF009E73);

  const AppColors.colorVisionDark()
      : background = const Color(0xFF101214),
        surface = const Color(0xFF171A1D),
        surfaceVariant = const Color(0xFF25292D),
        scaffoldBackground = const Color(0xFF101214),
        primary = const Color(0xFF56B4E9),
        primaryContainer = const Color(0xFF0072B2),
        onPrimary = Colors.black,
        text = const Color(0xFFF5F5F5),
        textMuted = const Color(0xFFD0D0D0),
        textLight = const Color(0xFFB2B2B2),
        divider = const Color(0xFF737373),
        error = const Color(0xFFFFB067),
        inputFill = const Color(0xFF25292D),
        inputBorder = const Color(0xFF737373),
        inputBorderFocused = const Color(0xFF56B4E9),
        disabled = const Color(0xFF777777),
        onDisabled = Colors.black,
        redactionColor = const Color(0xFFFFD166),
        encryptionColor = const Color(0xFF56B4E9),
        originalColor = const Color(0xFF42D6A4),
        successColor = const Color(0xFF42D6A4);

  static AppColors forBrightness(
    Brightness brightness, {
    AppColorProfile profile = AppColorProfile.standard,
  }) {
    return switch (profile) {
      AppColorProfile.highContrast => brightness == Brightness.dark
          ? const AppColors.highContrastDark()
          : const AppColors.highContrastLight(),
      AppColorProfile.colorVisionFriendly => brightness == Brightness.dark
          ? const AppColors.colorVisionDark()
          : const AppColors.colorVisionLight(),
      AppColorProfile.standard => brightness == Brightness.dark
          ? const AppColors.dark()
          : const AppColors.light(),
    };
  }

  /// Reads the exact palette selected by the app theme.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ??
      forBrightness(Theme.of(context).brightness);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) =>
      t < 0.5 || other is! AppColors ? this : other;
}
