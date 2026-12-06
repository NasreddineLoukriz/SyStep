import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'package:systep/src/core/infrastructure/adapters/local_fallback_guard_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/local_fallback_vault_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/local_habit_detection.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_guard_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_vault_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/gemini_dialogue_adapter.dart';
import 'package:systep/src/core/infrastructure/adapters/local_dialogue_engine.dart';
import 'package:systep/src/core/domain/ports/privacy_guard_port.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/domain/ports/habit_detection_port.dart';
import 'package:systep/src/core/domain/ports/dialogue_engine_port.dart';
import 'package:systep/src/core/domain/entities/gemini_api_status.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/infrastructure/config/settings_store.dart';
import 'package:systep/src/core/infrastructure/decima/decima_controller.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';

// BLoC Cubits
import 'package:systep/src/features/dialogue/logic/cubit/dialogue_cubit.dart';
import 'package:systep/src/features/dialogue/logic/dialogue_pipeline.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';
import 'package:systep/src/features/habits/logic/cubit/action_review_cubit.dart';
import 'package:systep/src/features/habits/logic/cubit/gentle_patterns_cubit.dart';
import 'package:systep/src/features/habits/logic/cubit/habits_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/privacy_cubit.dart';
import 'package:systep/src/features/privacy/logic/cubit/reflection_deletion_cubit.dart';

final getIt = GetIt.instance;

/// Initialize Hive local storage
Future<void> initializeHive() async {
  try {
    if (kIsWeb) {
      // path_provider has no documents directory on the web; Hive uses
      // IndexedDB there.
      await Hive.initFlutter();
    } else {
      final appDocDir = await getApplicationDocumentsDirectory();
      await Hive.initFlutter(appDocDir.path);
    }

    // Open boxes
    await Hive.openBox('systep_vault');
    await Hive.openBox('systep_actions');
    await Hive.openBox('systep_settings');
    await Hive.openBox('systep_dialogues');
    await Hive.openBox('gemini_dialogues');

    debugPrint('✓ Hive initialized successfully');
  } catch (e) {
    debugPrint('✗ Error initializing Hive: $e');
  }
}

/// Builds the dialogue engine from the resolved settings.
///
/// A Gemini key (saved setting, then dotenv) selects [GeminiDialogueAdapter];
/// otherwise, or if the adapter fails to build, [LocalDialogueEngine] is used.
/// The key value is never logged.
DialogueEnginePort buildDialogueEngine({
  required SettingsRepository settings,
  bool useLocalFallback = false,
}) {
  if (useLocalFallback) {
    debugPrint('📌 Using LocalDialogueEngine (dev mode)');
    return LocalDialogueEngine(languageCode: settings.languageCode);
  }

  final geminiKey = settings.resolveGeminiKey();
  if (geminiKey == null) {
    debugPrint('⚠ Gemini API key not configured');
    debugPrint('↓ Falling back to LocalDialogueEngine');
    return LocalDialogueEngine(languageCode: settings.languageCode);
  }

  try {
    debugPrint('✓ Gemini API key found');
    debugPrint('📌 Initializing GeminiDialogueAdapter...');
    final engine = GeminiDialogueAdapter(
      apiKey: geminiKey,
      languageCode: settings.languageCode,
    );
    debugPrint('✓ GeminiDialogueAdapter ready');
    return engine;
  } catch (e) {
    debugPrint('⚠ GeminiDialogueAdapter initialization failed: $e');
    debugPrint('↓ Falling back to LocalDialogueEngine');
    return LocalDialogueEngine(languageCode: settings.languageCode);
  }
}

/// Replaces the registered [DialogueEnginePort] (for example after the user
/// saved a new API key). Consumers must resolve the engine lazily.
Future<void> reRegisterDialogueEngine({bool useLocalFallback = false}) async {
  final engine = buildDialogueEngine(
    settings: getIt<SettingsRepository>(),
    useLocalFallback: useLocalFallback,
  );
  if (getIt.isRegistered<DialogueEnginePort>()) {
    await getIt.unregister<DialogueEnginePort>();
  }
  getIt.registerSingleton<DialogueEnginePort>(engine);
  await _registerCubits();
}

/// Validates a pasted Gemini key and, when it is valid, replaces the active
/// dialogue engine immediately. The key itself is never logged.
Future<GeminiApiValidation> validateAndApplyGeminiKey(String? key) async {
  final candidate = key?.trim();
  if (candidate == null || candidate.isEmpty) {
    // The caller already removed the saved key, so rebuild from the remaining
    // sources (dotenv or the local fallback engine).
    await reRegisterDialogueEngine();
    return const GeminiApiValidation(GeminiApiStatus.missing);
  }

  final validation = await GeminiDialogueAdapter.validateApiKey(candidate);
  if (!validation.isReady) return validation;

  final engine = GeminiDialogueAdapter(
    apiKey: candidate,
    languageCode: getIt<SettingsRepository>().languageCode,
  );
  if (getIt.isRegistered<DialogueEnginePort>()) {
    await getIt.unregister<DialogueEnginePort>();
  }
  getIt.registerSingleton<DialogueEnginePort>(engine);
  await _registerCubits();
  return validation;
}

/// Checks a key without replacing the active engine or changing settings.
Future<GeminiApiValidation> validateGeminiKey(String? key) =>
    GeminiDialogueAdapter.validateApiKey(key);

/// How long to wait for the SyCore server before using the local fallback.
const Duration _sycoreTimeout = Duration(seconds: 8);

/// Builds the encrypted storage: SyCore when the server is reachable,
/// otherwise the local fallback vault.
Future<EncryptedStoragePort> buildEncryptedStorage({
  required SettingsRepository settings,
  bool useLocalFallback = false,
}) async {
  Future<EncryptedStoragePort> fallback() async {
    final vault = LocalFallbackVaultAdapter();
    try {
      await vault.initialize();
    } catch (e) {
      debugPrint('⚠ LocalFallbackVaultAdapter initialize failed: $e');
    }
    return vault;
  }

  if (useLocalFallback) {
    debugPrint('📌 Using LocalFallbackVaultAdapter (dev mode)');
    return fallback();
  }

  // A public web page cannot reach the default http://127.0.0.1 server, and
  // browsers may show a "local network" permission prompt. On the web, try
  // SyCore only when a URL was set explicitly in Settings.
  if (kIsWeb && !settings.hasExplicitSycoreUrl) {
    debugPrint('📌 Web: no SyCore URL configured, using the local vault');
    return fallback();
  }

  try {
    debugPrint('📌 Initializing real SyCoreVaultAdapter...');
    final realVault = SyCoreVaultAdapter(serverUrl: settings.activeSycoreUrl);
    await realVault.initialize().timeout(_sycoreTimeout);
    debugPrint('✓ SyCoreVaultAdapter ready');
    return realVault;
  } catch (e) {
    debugPrint('⚠ SyCoreVaultAdapter initialization failed: $e');
    debugPrint('↓ Falling back to LocalFallbackVaultAdapter');
    return fallback();
  }
}

/// Registers the cubits with the CURRENT storage and engine. They are
/// re-created when an adapter is replaced so none keeps a stale reference.
Future<void> _registerCubits() async {
  final encryptedStorage = getIt<EncryptedStoragePort>();
  Future<void> replace<T extends Object>(T instance) async {
    if (getIt.isRegistered<T>()) {
      final old = getIt<T>();
      await getIt.unregister<T>();
      if (old is Cubit) await old.close();
    }
    getIt.registerSingleton<T>(instance);
  }

  await replace<HabitDetectionPort>(
    LocalHabitDetection(vault: encryptedStorage),
  );
  await replace<ActionReviewCubit>(
    ActionReviewCubit(habitDetection: getIt<HabitDetectionPort>()),
  );
  await replace<GentlePatternsCubit>(
    GentlePatternsCubit(habitDetection: getIt<HabitDetectionPort>()),
  );
  await replace<DialogueCubit>(
    DialogueCubit(encryptedStorage: encryptedStorage),
  );
  await replace<HabitsCubit>(HabitsCubit(encryptedStorage: encryptedStorage));
  await replace<PrivacyCubit>(
    PrivacyCubit(
      encryptedStorage: encryptedStorage,
      serverUrl: getIt<SettingsRepository>().activeSycoreUrl,
    ),
  );
}

/// Rebuilds the storage adapter with the saved SyCore URL and applies it
/// immediately. Returns true when the SyCore server was reachable, false when
/// the local fallback vault is in use.
Future<bool> reRegisterEncryptedStorage({bool useLocalFallback = false}) async {
  final settings = getIt<SettingsRepository>();
  settings.markSycoreUrlApplied();
  final storage = await buildEncryptedStorage(
    settings: settings,
    useLocalFallback: useLocalFallback,
  );
  if (getIt.isRegistered<EncryptedStoragePort>()) {
    final oldStorage = getIt<EncryptedStoragePort>();
    if (oldStorage is SyCoreVaultAdapter) {
      oldStorage.dispose();
    }
    await getIt.unregister<EncryptedStoragePort>();
  }
  getIt.registerSingleton<EncryptedStoragePort>(storage);
  await _registerCubits();
  return storage is SyCoreVaultAdapter;
}

/// Set up dependency injection with real adapters by default
Future<void> setupServiceLocator({bool useLocalFallback = false}) async {
  try {
    // ============================================================
    // SETTINGS: saved setting > dotenv > default
    // ============================================================
    final settings = SettingsRepository(HiveSettingsStore());
    getIt.registerSingleton<SettingsRepository>(settings);

    // ============================================================
    // OPTIONAL DECIMA: Android/Linux only, never downloaded automatically.
    // Rules keep working while the model is absent or warming up.
    // ============================================================
    final decima = createDecimaController(settings);
    getIt.registerSingleton<DecimaController>(decima);
    await decima.initialize();

    // ============================================================
    // PRIVACY GUARD: Real sycore_guard v0.5 adapter by default
    // ============================================================
    if (!useLocalFallback) {
      try {
        debugPrint('📌 Initializing real SycoreGuardAdapter...');
        final realGuard = SycoreGuardAdapter(
          classifier: () => decima.classifier,
        );
        getIt.registerSingleton<PrivacyGuardPort>(realGuard);
        debugPrint('✓ SycoreGuardAdapter registered successfully');
      } catch (e) {
        debugPrint('⚠ SycoreGuardAdapter initialization failed: $e');
        debugPrint('↓ Falling back to LocalFallbackGuardAdapter');
        getIt.registerSingleton<PrivacyGuardPort>(LocalFallbackGuardAdapter());
      }
    } else {
      debugPrint('📌 Using LocalFallbackGuardAdapter (dev mode)');
      getIt.registerSingleton<PrivacyGuardPort>(LocalFallbackGuardAdapter());
    }

    // ============================================================
    // ENCRYPTED STORAGE: SyCore if reachable, else local fallback
    // ============================================================
    getIt.registerSingleton<EncryptedStoragePort>(
      await buildEncryptedStorage(
        settings: settings,
        useLocalFallback: useLocalFallback,
      ),
    );

    // ============================================================
    // DIALOGUE ENGINE: Gemini if a key is configured, else local
    // ============================================================
    getIt.registerSingleton<DialogueEnginePort>(
      buildDialogueEngine(
        settings: settings,
        useLocalFallback: useLocalFallback,
      ),
    );

    // ============================================================
    // BLoC CUBITS + SESSION RECORDER + PIPELINE
    // ============================================================
    final privacyGuard = getIt<PrivacyGuardPort>();
    await _registerCubits();

    getIt.registerSingleton<SettingsCubit>(
      SettingsCubit(
        settings,
        onGeminiKeyChanged: validateAndApplyGeminiKey,
        onValidateGeminiKey: validateGeminiKey,
        onLanguageChanged: () =>
            reRegisterDialogueEngine(useLocalFallback: useLocalFallback),
        onSycoreUrlChanged: () =>
            reRegisterEncryptedStorage(useLocalFallback: useLocalFallback),
      ),
    );

    // Both resolve their dependency lazily on every call, so replaced
    // adapters are used immediately.
    final recorder = SessionRecorder(() => getIt<EncryptedStoragePort>());
    getIt.registerSingleton<SessionRecorder>(recorder);
    getIt.registerSingleton<ReflectionDeletionCubit>(
      ReflectionDeletionCubit(
        recorder: recorder,
        habitDetection: () => getIt<HabitDetectionPort>(),
        refreshGentlePatterns: () => getIt<GentlePatternsCubit>().refresh(),
      ),
    );
    getIt.registerSingleton<DialoguePipeline>(
      DialoguePipeline(
        guard: privacyGuard,
        engine: () => getIt<DialogueEnginePort>(),
        recorder: recorder,
      ),
    );

    debugPrint('✓ Service Locator initialized successfully');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('Pipeline Configuration:');
    debugPrint('  Privacy Guard: ${getIt<PrivacyGuardPort>().runtimeType}');
    debugPrint('  Decima: ${decima.state.value.phase.name}');
    debugPrint(
      '  Encrypted Storage: ${getIt<EncryptedStoragePort>().runtimeType}',
    );
    debugPrint('  Dialogue Engine: ${getIt<DialogueEnginePort>().runtimeType}');
    debugPrint('  DialogueCubit: registered');
    debugPrint('  HabitsCubit: registered');
    debugPrint('  GentlePatternsCubit: registered');
    debugPrint('  PrivacyCubit: registered');
    debugPrint('  ReflectionDeletionCubit: registered');
    debugPrint('  SettingsCubit: registered');
    debugPrint('  SessionRecorder: registered');
    debugPrint('  DialoguePipeline: registered');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  } catch (e) {
    debugPrint('✗ Critical error initializing Service Locator: $e');
    rethrow;
  }
}
