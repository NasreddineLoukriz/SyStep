import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'settings_store.dart';

/// Looks up a value in the (optional) dotenv layer. Returns null when dotenv
/// was never initialized, so callers never hit `NotInitializedError`.
String? dotenvLookup(String key) {
  if (!dotenv.isInitialized) return null;
  return dotenv.env[key];
}

/// Resolves application settings with the precedence:
/// saved setting > dotenv > default.
///
/// Secrets are never logged and never exposed through `toString()`.
class SettingsRepository {
  SettingsRepository(
    this._store, {
    String? Function(String key) envLookup = dotenvLookup,
  }) : _env = envLookup {
    activeSycoreUrl = resolveSycoreUrl();
  }

  static const String geminiKeyKey = 'gemini_api_key';
  static const String sycoreUrlKey = 'sycore_server_url';
  static const String languageKey = 'language_code';
  static const String themeModeKey = 'theme_mode';
  static const String decimaEnabledKey = 'decima_enabled';
  static const String colorProfileKey = 'color_profile';

  static const String defaultSycoreUrl = 'http://127.0.0.1:8787';
  static const String defaultLanguage =
      String.fromEnvironment('SYSTEP_DEFAULT_LOCALE', defaultValue: 'ar');
  static const Set<String> supportedLanguages = {'ar', 'en'};
  static const Set<String> supportedThemeModes = {'system', 'light', 'dark'};
  static const Set<String> supportedColorProfiles = {
    'standard',
    'high_contrast',
    'color_vision_friendly',
  };

  final SettingsStore _store;
  final String? Function(String key) _env;

  /// SyCore URL the storage adapter is currently connected with. It changes
  /// only when [markSycoreUrlApplied] is called after the adapter was rebuilt,
  /// so the UI never shows a URL that differs from the connection in use.
  late String activeSycoreUrl;

  /// Records that the storage adapter now uses [resolveSycoreUrl].
  void markSycoreUrlApplied() => activeSycoreUrl = resolveSycoreUrl();

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  String? resolveGeminiKey() =>
      _nonEmpty(_store.read(geminiKeyKey)) ?? _nonEmpty(_env('GEMINI_API_KEY'));

  String resolveSycoreUrl() =>
      _nonEmpty(_store.read(sycoreUrlKey)) ??
      _nonEmpty(_env('SYCORE_SERVER_URL')) ??
      defaultSycoreUrl;

  bool get hasGeminiKey => resolveGeminiKey() != null;

  bool get decimaEnabled => _store.read(decimaEnabledKey) == 'true';

  Future<void> saveDecimaEnabled(bool enabled) =>
      _store.write(decimaEnabledKey, enabled ? 'true' : 'false');

  /// True when the user (or a `.env` file) set a SyCore URL, as opposed to the
  /// built-in local default.
  bool get hasExplicitSycoreUrl =>
      _nonEmpty(_store.read(sycoreUrlKey)) != null ||
      _nonEmpty(_env('SYCORE_SERVER_URL')) != null;

  String get languageCode {
    final saved = _store.read(languageKey);
    return supportedLanguages.contains(saved) ? saved! : defaultLanguage;
  }

  /// One of `system`, `light`, `dark`. Defaults to `system`.
  String get colorProfileName {
    final saved = _store.read(colorProfileKey);
    return supportedColorProfiles.contains(saved) ? saved! : 'standard';
  }

  String get themeModeName {
    final saved = _store.read(themeModeKey);
    return supportedThemeModes.contains(saved) ? saved! : 'system';
  }

  Future<void> saveGeminiKey(String? key) =>
      _store.write(geminiKeyKey, _nonEmpty(key));

  /// A null or empty value resets to the default/dotenv value.
  Future<void> saveSycoreUrl(String? url) =>
      _store.write(sycoreUrlKey, _nonEmpty(url));

  Future<void> saveLanguage(String code) {
    if (!supportedLanguages.contains(code)) {
      throw ArgumentError.value(code, 'code', 'Unsupported language');
    }
    return _store.write(languageKey, code);
  }

  Future<void> saveColorProfile(String name) {
    if (!supportedColorProfiles.contains(name)) {
      throw ArgumentError.value(name, 'name', 'Unsupported color profile');
    }
    return _store.write(colorProfileKey, name);
  }

  Future<void> saveThemeMode(String name) {
    if (!supportedThemeModes.contains(name)) {
      throw ArgumentError.value(name, 'name', 'Unsupported theme mode');
    }
    return _store.write(themeModeKey, name);
  }
}
