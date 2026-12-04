import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/app/settings/settings_dialog.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/domain/entities/gemini_api_status.dart';
import 'package:systep/src/core/design_system/index.dart';
import 'package:systep/src/core/infrastructure/config/settings_store.dart';

SettingsRepository _repo(
  MemorySettingsStore store, {
  Map<String, String> env = const {},
}) =>
    SettingsRepository(store, envLookup: (key) => env[key]);

void main() {
  group('SettingsRepository precedence: saved > dotenv > default', () {
    test('uses defaults when nothing is set', () {
      final repo = _repo(MemorySettingsStore());
      expect(repo.resolveGeminiKey(), isNull);
      expect(repo.hasGeminiKey, isFalse);
      expect(repo.resolveSycoreUrl(), SettingsRepository.defaultSycoreUrl);
      expect(repo.languageCode, SettingsRepository.defaultLanguage);
      expect(repo.themeModeName, 'system');
    });

    test('falls back to dotenv values', () {
      final repo = _repo(
        MemorySettingsStore(),
        env: {
          'GEMINI_API_KEY': 'env-key',
          'SYCORE_SERVER_URL': 'http://env.example:1',
        },
      );
      expect(repo.resolveGeminiKey(), 'env-key');
      expect(repo.resolveSycoreUrl(), 'http://env.example:1');
    });

    test('saved values win over dotenv', () {
      final repo = _repo(
        MemorySettingsStore({
          'gemini_api_key': 'saved-key',
          'sycore_server_url': 'http://saved.example:2',
        }),
        env: {
          'GEMINI_API_KEY': 'env-key',
          'SYCORE_SERVER_URL': 'http://env.example:1',
        },
      );
      expect(repo.resolveGeminiKey(), 'saved-key');
      expect(repo.resolveSycoreUrl(), 'http://saved.example:2');
    });

    test('blank saved values fall through to the next layer', () {
      final repo = _repo(
        MemorySettingsStore({'gemini_api_key': '   '}),
        env: {'GEMINI_API_KEY': 'env-key'},
      );
      expect(repo.resolveGeminiKey(), 'env-key');
    });

    test('does not throw when dotenv was never initialized', () {
      // The default lookup must be safe without a loaded .env file.
      expect(dotenv.isInitialized, isFalse);
      final repo = SettingsRepository(MemorySettingsStore());
      expect(repo.resolveGeminiKey(), isNull);
      expect(repo.resolveSycoreUrl(), SettingsRepository.defaultSycoreUrl);
    });

    test('hasExplicitSycoreUrl is false for the built-in default only', () async {
      final repo = _repo(MemorySettingsStore());
      expect(repo.hasExplicitSycoreUrl, isFalse);

      await repo.saveSycoreUrl('http://my.server:1');
      expect(repo.hasExplicitSycoreUrl, isTrue);

      await repo.saveSycoreUrl('');
      expect(repo.hasExplicitSycoreUrl, isFalse);

      final fromEnv = _repo(
        MemorySettingsStore(),
        env: {'SYCORE_SERVER_URL': 'http://env.server:2'},
      );
      expect(fromEnv.hasExplicitSycoreUrl, isTrue);
    });

    test('Decima is disabled by default and persists its preference', () async {
      final store = MemorySettingsStore();
      final repo = _repo(store);
      expect(repo.decimaEnabled, isFalse);

      await repo.saveDecimaEnabled(true);
      expect(repo.decimaEnabled, isTrue);
      expect(store.read('decima_enabled'), 'true');

      await repo.saveDecimaEnabled(false);
      expect(repo.decimaEnabled, isFalse);
    });

    test('invalid saved language and theme fall back to defaults', () {
      final repo = _repo(
        MemorySettingsStore({'language_code': 'xx', 'theme_mode': 'neon'}),
      );
      expect(repo.languageCode, SettingsRepository.defaultLanguage);
      expect(repo.themeModeName, 'system');
    });

    test('rejects unsupported language and theme on save', () {
      final repo = _repo(MemorySettingsStore());
      expect(() => repo.saveLanguage('fr'), throwsArgumentError);
      expect(() => repo.saveThemeMode('neon'), throwsArgumentError);
      expect(() => repo.saveColorProfile('neon'), throwsArgumentError);
    });

    test('activeSycoreUrl changes only when the adapter applied the new URL',
        () async {
      final repo = _repo(MemorySettingsStore());
      final before = repo.activeSycoreUrl;

      await repo.saveSycoreUrl('http://changed.example:3');
      expect(repo.resolveSycoreUrl(), 'http://changed.example:3');
      expect(repo.activeSycoreUrl, before);

      repo.markSycoreUrlApplied();
      expect(repo.activeSycoreUrl, 'http://changed.example:3');
    });
  });

  group('SettingsCubit', () {
    test('starts from defaults: ar, system theme', () {
      final cubit = SettingsCubit(_repo(MemorySettingsStore()));
      expect(cubit.state.languageCode, SettingsRepository.defaultLanguage);
      expect(cubit.state.themeMode, ThemeMode.system);
      expect(cubit.state.hasGeminiKey, isFalse);
    });

    test('toggles language and persists it', () async {
      final store = MemorySettingsStore();
      final cubit = SettingsCubit(_repo(store));
      const other =
          SettingsRepository.defaultLanguage == 'ar' ? 'en' : 'ar';

      await cubit.toggleLanguage();
      expect(cubit.state.languageCode, other);
      expect(store.read('language_code'), other);
      await cubit.toggleLanguage();
      expect(cubit.state.languageCode, SettingsRepository.defaultLanguage);
    });

    test('rebuilds the dialogue engine callback when language changes',
        () async {
      var rebuilt = 0;
      final store = MemorySettingsStore();
      final cubit = SettingsCubit(
        _repo(store),
        onLanguageChanged: () async => rebuilt++,
      );

      await cubit.toggleLanguage();

      const other =
          SettingsRepository.defaultLanguage == 'ar' ? 'en' : 'ar';
      expect(rebuilt, 1);
      expect(cubit.state.languageCode, other);
      expect(store.read('language_code'), other);
    });

    test('sets and persists the accessibility color profile', () async {
      final store = MemorySettingsStore();
      final cubit = SettingsCubit(_repo(store));

      await cubit.setColorProfile(AppColorProfile.highContrast);
      expect(cubit.state.colorProfile, AppColorProfile.highContrast);
      expect(store.read('color_profile'), 'high_contrast');

      await cubit.setColorProfile(AppColorProfile.colorVisionFriendly);
      expect(cubit.state.colorProfile, AppColorProfile.colorVisionFriendly);
      expect(store.read('color_profile'), 'color_vision_friendly');
    });

    test('restores the saved accessibility color profile', () {
      final cubit = SettingsCubit(
        _repo(MemorySettingsStore({'color_profile': 'color_vision_friendly'})),
      );
      expect(cubit.state.colorProfile, AppColorProfile.colorVisionFriendly);
    });

    test('sets and persists the theme mode', () async {
      final store = MemorySettingsStore();
      final cubit = SettingsCubit(_repo(store));
      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state.themeMode, ThemeMode.dark);
      expect(store.read('theme_mode'), 'dark');
    });

    test('restores persisted language and theme on creation', () {
      final cubit = SettingsCubit(
        _repo(MemorySettingsStore({'language_code': 'en', 'theme_mode': 'light'})),
      );
      expect(cubit.state.languageCode, 'en');
      expect(cubit.state.themeMode, ThemeMode.light);
    });

    test('saving a key notifies the callback and never exposes the key',
        () async {
      var notified = 0;
      final store = MemorySettingsStore();
      final cubit = SettingsCubit(
        _repo(store),
        onGeminiKeyChanged: (_) async { notified++; return const GeminiApiValidation(GeminiApiStatus.ready); },
      );

      await cubit.saveSettings(geminiKey: 'super-secret-key');

      expect(notified, 1);
      expect(cubit.state.hasGeminiKey, isTrue);
      expect(store.read('gemini_api_key'), 'super-secret-key');
      expect(cubit.state.toString(), isNot(contains('super-secret-key')));
    });

    test('an empty key means "no change" and does not notify', () async {
      var notified = 0;
      final store = MemorySettingsStore({'gemini_api_key': 'kept'});
      final cubit = SettingsCubit(
        _repo(store),
        onGeminiKeyChanged: (_) async { notified++; return const GeminiApiValidation(GeminiApiStatus.ready); },
      );

      await cubit.saveSettings(geminiKey: '');

      expect(notified, 0);
      expect(store.read('gemini_api_key'), 'kept');
    });

    test('clearGeminiKey removes the key and notifies', () async {
      var notified = 0;
      final store = MemorySettingsStore({'gemini_api_key': 'kept'});
      final cubit = SettingsCubit(
        _repo(store),
        onGeminiKeyChanged: (_) async { notified++; return const GeminiApiValidation(GeminiApiStatus.ready); },
      );

      await cubit.saveSettings(clearGeminiKey: true);

      expect(notified, 1);
      expect(store.read('gemini_api_key'), isNull);
      expect(cubit.state.hasGeminiKey, isFalse);
    });

    test('an invalid key is reported and does not replace the saved key', () async {
      final store = MemorySettingsStore({'gemini_api_key': 'known-good'});
      final cubit = SettingsCubit(
        _repo(store),
        onGeminiKeyChanged: (_) async =>
            const GeminiApiValidation(GeminiApiStatus.invalidOrUnavailable),
      );

      final result = await cubit.saveSettings(geminiKey: 'bad-key');

      expect(result.geminiKeyChanged, isFalse);
      expect(result.geminiValidation!.status,
          GeminiApiStatus.invalidOrUnavailable);
      expect(store.read('gemini_api_key'), 'known-good');
    });

    test('can validate a saved key without replacing it', () async {
      final cubit = SettingsCubit(
        _repo(MemorySettingsStore({'gemini_api_key': 'saved'})),
        onValidateGeminiKey: (key) async {
          expect(key, 'saved');
          return const GeminiApiValidation(GeminiApiStatus.ready);
        },
      );

      final validation = await cubit.validateGeminiKey(null);
      expect(validation.isReady, isTrue);
    });

    test('changing the SyCore URL rebuilds the adapter immediately', () async {
      final repo = _repo(MemorySettingsStore());
      var rebuilt = 0;
      final cubit = SettingsCubit(
        repo,
        onSycoreUrlChanged: () async {
          rebuilt++;
          repo.markSycoreUrlApplied();
          return true;
        },
      );

      final result = await cubit.saveSettings(sycoreUrl: 'http://other.example:9');

      expect(rebuilt, 1);
      expect(result.sycoreUrlChanged, isTrue);
      expect(result.sycoreConnected, isTrue);
      // The UI state shows the URL now in use, no restart needed.
      expect(cubit.state.sycoreServerUrl, 'http://other.example:9');
    });

    test('reports when the new SyCore server is unreachable', () async {
      final repo = _repo(MemorySettingsStore());
      final cubit = SettingsCubit(
        repo,
        onSycoreUrlChanged: () async {
          repo.markSycoreUrlApplied();
          return false;
        },
      );

      final result = await cubit.saveSettings(sycoreUrl: 'http://down.example:9');

      expect(result.sycoreConnected, isFalse);
      expect(describeSaveResult(result), contains('التخزين المحلي'));
    });

    test('saving the same URL does not rebuild the adapter', () async {
      final repo = _repo(MemorySettingsStore());
      var rebuilt = 0;
      final cubit = SettingsCubit(
        repo,
        onSycoreUrlChanged: () async {
          rebuilt++;
          return true;
        },
      );

      final result = await cubit.saveSettings(
        sycoreUrl: SettingsRepository.defaultSycoreUrl,
      );

      expect(rebuilt, 0);
      expect(result.sycoreUrlChanged, isFalse);
      expect(describeSaveResult(result), isNull);
    });

    test('resetting the URL to empty goes back to the default', () async {
      final repo = _repo(MemorySettingsStore());
      final cubit = SettingsCubit(
        repo,
        onSycoreUrlChanged: () async {
          repo.markSycoreUrlApplied();
          return true;
        },
      );
      await cubit.saveSettings(sycoreUrl: 'http://other.example:9');
      await cubit.saveSettings(sycoreUrl: '');

      expect(cubit.state.sycoreServerUrl, SettingsRepository.defaultSycoreUrl);
    });

    test('a pasted key is applied immediately and reported', () async {
      var engineRebuilt = 0;
      final cubit = SettingsCubit(
        _repo(MemorySettingsStore()),
        onGeminiKeyChanged: (_) async { engineRebuilt++; return const GeminiApiValidation(GeminiApiStatus.ready); },
      );

      final result = await cubit.saveSettings(geminiKey: 'pasted-key');

      expect(engineRebuilt, 1);
      expect(result.geminiKeyChanged, isTrue);
      expect(describeSaveResult(result), contains('Gemini'));
    });
  });

  group('validateServerUrl', () {
    test('accepts empty, http and https URLs', () {
      expect(validateServerUrl(null), isNull);
      expect(validateServerUrl('  '), isNull);
      expect(validateServerUrl('http://127.0.0.1:8787'), isNull);
      expect(validateServerUrl('https://sycore.example.com'), isNull);
    });

    test('rejects other schemes and missing hosts', () {
      expect(validateServerUrl('ftp://example.com'), isNotNull);
      expect(validateServerUrl('example.com'), isNotNull);
      expect(validateServerUrl('http://'), isNotNull);
      expect(validateServerUrl('not a url'), isNotNull);
    });
  });
}
