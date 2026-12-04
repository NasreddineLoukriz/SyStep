import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/domain/entities/gemini_api_status.dart';
import 'package:systep/src/core/design_system/index.dart';

/// Immutable app-level settings. Never holds the API key itself, only
/// whether one is available.
@immutable
class AppSettings {
  const AppSettings({
    required this.languageCode,
    required this.themeMode,
    required this.sycoreServerUrl,
    required this.hasGeminiKey,
    required this.colorProfile,
  });

  final String languageCode;
  final ThemeMode themeMode;
  final String sycoreServerUrl;
  final bool hasGeminiKey;
  final AppColorProfile colorProfile;

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    String? sycoreServerUrl,
    bool? hasGeminiKey,
    AppColorProfile? colorProfile,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      sycoreServerUrl: sycoreServerUrl ?? this.sycoreServerUrl,
      hasGeminiKey: hasGeminiKey ?? this.hasGeminiKey,
      colorProfile: colorProfile ?? this.colorProfile,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.languageCode == languageCode &&
      other.themeMode == themeMode &&
      other.sycoreServerUrl == sycoreServerUrl &&
      other.hasGeminiKey == hasGeminiKey &&
      other.colorProfile == colorProfile;

  @override
  int get hashCode => Object.hash(
        languageCode,
        themeMode,
        sycoreServerUrl,
        hasGeminiKey,
        colorProfile,
      );
}

ThemeMode _themeModeFromName(String name) {
  switch (name) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

String _themeModeToName(ThemeMode mode) {
  switch (mode) {
    case ThemeMode.light:
      return 'light';
    case ThemeMode.dark:
      return 'dark';
    case ThemeMode.system:
      return 'system';
  }
}

/// What changed when settings were saved, so the UI can tell the user.
@immutable
class SettingsSaveResult {
  const SettingsSaveResult({
    this.geminiKeyChanged = false,
    this.geminiValidation,
    this.sycoreUrlChanged = false,
    this.sycoreConnected,
  });

  final bool geminiKeyChanged;

  /// Result of validating the pasted key. It is null when no key was changed.
  final GeminiApiValidation? geminiValidation;
  final bool sycoreUrlChanged;

  /// Only set when [sycoreUrlChanged]: whether the SyCore server was reachable
  /// with the new URL (false means the local fallback storage is in use).
  final bool? sycoreConnected;
}

class SettingsCubit extends Cubit<AppSettings> {
  /// - [onGeminiKeyChanged]: rebuilds the dialogue engine.
  /// - [onSycoreUrlChanged]: rebuilds the storage adapter and returns whether
  ///   the SyCore server was reachable. It must call
  ///   `SettingsRepository.markSycoreUrlApplied`.
  SettingsCubit(
    this._repository, {
    Future<GeminiApiValidation> Function(String? key)? onGeminiKeyChanged,
    Future<GeminiApiValidation> Function(String? key)? onValidateGeminiKey,
    Future<void> Function()? onLanguageChanged,
    Future<bool> Function()? onSycoreUrlChanged,
  })  : _onGeminiKeyChanged = onGeminiKeyChanged,
        _onValidateGeminiKey = onValidateGeminiKey,
        _onLanguageChanged = onLanguageChanged,
        _onSycoreUrlChanged = onSycoreUrlChanged,
        super(_read(_repository));

  final SettingsRepository _repository;
  final Future<GeminiApiValidation> Function(String? key)?
      _onGeminiKeyChanged;
  final Future<GeminiApiValidation> Function(String? key)?
      _onValidateGeminiKey;
  final Future<void> Function()? _onLanguageChanged;
  final Future<bool> Function()? _onSycoreUrlChanged;

  static AppSettings _read(SettingsRepository repo) {
    return AppSettings(
      languageCode: repo.languageCode,
      themeMode: _themeModeFromName(repo.themeModeName),
      sycoreServerUrl: repo.activeSycoreUrl,
      hasGeminiKey: repo.hasGeminiKey,
      colorProfile: AppColorProfileStorage.fromStorage(repo.colorProfileName),
    );
  }

  Future<void> toggleLanguage() async {
    final next = state.languageCode == 'ar' ? 'en' : 'ar';
    await _repository.saveLanguage(next);
    // Recreate Gemini/local engine so all *new* replies use the selected UI
    // language. Existing conversation messages are intentionally unchanged.
    await _onLanguageChanged?.call();
    emit(state.copyWith(languageCode: next));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _repository.saveThemeMode(_themeModeToName(mode));
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setColorProfile(AppColorProfile profile) async {
    await _repository.saveColorProfile(profile.storageName);
    emit(state.copyWith(colorProfile: profile));
  }

  /// Checks a draft key (or the saved key when [draftKey] is empty) using a
  /// fixed health-check prompt. It never sends a user message.
  Future<GeminiApiValidation> validateGeminiKey(String? draftKey) async {
    final candidate = draftKey?.trim();
    final key = candidate == null || candidate.isEmpty
        ? _repository.resolveGeminiKey()
        : candidate;
    final callback = _onValidateGeminiKey;
    if (callback == null) {
      return GeminiApiValidation(
        key == null ? GeminiApiStatus.missing : GeminiApiStatus.ready,
      );
    }
    return callback(key);
  }

  /// Saves values from the settings dialog and applies them immediately.
  ///
  /// - [geminiKey]: null or empty means "no change".
  /// - [clearGeminiKey]: removes the saved key.
  /// - [sycoreUrl]: null means "no change"; empty resets to the default.
  Future<SettingsSaveResult> saveSettings({
    String? geminiKey,
    bool clearGeminiKey = false,
    String? sycoreUrl,
  }) async {
    var keyChanged = false;
    GeminiApiValidation? geminiValidation;
    if (clearGeminiKey) {
      await _repository.saveGeminiKey(null);
      keyChanged = true;
      geminiValidation = await _applyGeminiKey(null);
    } else if (geminiKey != null && geminiKey.trim().isNotEmpty) {
      final candidate = geminiKey.trim();
      geminiValidation = await _applyGeminiKey(candidate);
      // Invalid/unavailable keys never replace the current stored key or
      // registered engine.
      if (geminiValidation.isReady) {
        await _repository.saveGeminiKey(candidate);
        keyChanged = true;
      }
    }

    var urlChanged = false;
    bool? connected;
    if (sycoreUrl != null) {
      await _repository.saveSycoreUrl(sycoreUrl);
      urlChanged =
          _repository.resolveSycoreUrl() != _repository.activeSycoreUrl;
      if (urlChanged) {
        final callback = _onSycoreUrlChanged;
        if (callback != null) {
          connected = await callback();
        } else {
          _repository.markSycoreUrlApplied();
        }
      }
    }

    emit(state.copyWith(
      hasGeminiKey: _repository.hasGeminiKey,
      sycoreServerUrl: _repository.activeSycoreUrl,
    ));
    return SettingsSaveResult(
      geminiKeyChanged: keyChanged,
      geminiValidation: geminiValidation,
      sycoreUrlChanged: urlChanged,
      sycoreConnected: connected,
    );
  }

  Future<GeminiApiValidation> _applyGeminiKey(String? key) async {
    final callback = _onGeminiKeyChanged;
    if (callback == null) {
      return GeminiApiValidation(
        key == null ? GeminiApiStatus.missing : GeminiApiStatus.ready,
      );
    }
    return callback(key);
  }

}
