import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:systep/main.dart';
import 'package:systep/src/app/responsive/adaptive_screen_util.dart';
import 'package:systep/src/app/settings/settings_cubit.dart';
import 'package:systep/src/core/domain/ports/encrypted_storage_port.dart';
import 'package:systep/src/core/infrastructure/adapters/sycore_guard_adapter.dart';
import 'package:systep/src/core/infrastructure/config/service_locator.dart';
import 'package:systep/src/core/infrastructure/config/settings_repository.dart';
import 'package:systep/src/core/infrastructure/config/settings_store.dart';
import 'package:systep/src/features/dialogue/logic/dialogue_pipeline.dart';
import 'package:systep/src/core/widgets/cloud_handoff_card.dart';
import 'package:systep/src/features/dialogue/logic/session_recorder.dart';

import 'helpers/app_test_dependencies.dart';
import 'helpers/fakes.dart';

/// UI-level check of the whole flow with the REAL local guard:
/// type -> redact -> engine (redacted only) -> rehydrate -> save -> Privacy Shield.
void main() {
  late MemoryEncryptedStorage storage;
  late RecordingEngine engine;
  late SessionRecorder recorder;
  late SettingsCubit cubit;

  Future<void> pumpApp(
    WidgetTester tester, {
    String reply = 'reply',
    Map<String, dynamic>? metadata,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await getIt.reset();
    storage = MemoryEncryptedStorage();
    engine = RecordingEngine(replyText: reply, metadata: metadata);
    recorder = SessionRecorder(() => getIt<EncryptedStoragePort>());

    final repo = SettingsRepository(
      MemorySettingsStore(),
      envLookup: (_) => null,
    );
    getIt
      ..registerSingleton<SettingsRepository>(repo)
      ..registerSingleton<EncryptedStoragePort>(storage)
      ..registerSingleton<SessionRecorder>(recorder)
      ..registerSingleton<DialoguePipeline>(
        DialoguePipeline(
          guard: SycoreGuardAdapter(),
          engine: () => engine,
          recorder: recorder,
        ),
      );
    registerAppFeatureDependencies(
      encryptedStorage: storage,
      recorder: recorder,
    );
    cubit = SettingsCubit(repo);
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

  Future<void> sendMessage(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
  }

  testWidgets('the engine never sees the number; the reply shows it restored', (
    tester,
  ) async {
    await pumpApp(tester, reply: 'اتصل بـ [CONTACT_1] غدًا');

    await sendMessage(tester, 'رقمي 0550123456');

    // The engine received only redacted text.
    expect(engine.receivedMessages, hasLength(1));
    expect(engine.receivedMessages.single, isNot(contains('0550123456')));
    expect(engine.receivedMessages.single, contains('[CONTACT_1]'));

    // The user sees their own text and the reply with the number restored.
    expect(find.text('رقمي 0550123456'), findsOneWidget);
    expect(find.text('اتصل بـ 0550123456 غدًا'), findsOneWidget);
    expect(find.textContaining('[CONTACT_1]'), findsNothing);
  });

  testWidgets('shows only the redacted cloud handoff in an expandable card', (
    tester,
  ) async {
    await pumpApp(tester);

    await sendMessage(tester, 'رقمي 0550123456');

    expect(find.text('عرض ما أُرسل إلى Gemini'), findsOneWidget);
    expect(
      find.text('رقمي 0550123456'),
      findsOneWidget,
    ); // local user bubble only

    await tester.tap(find.text('عرض ما أُرسل إلى Gemini'));
    await tester.pumpAndSettle();

    expect(find.text('النص المحجوب الذي استلمه Gemini:'), findsOneWidget);
    final handoff = find.byType(CloudHandoffCard);
    expect(
      find.descendant(
        of: handoff,
        matching: find.textContaining('[CONTACT_1]'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: handoff, matching: find.textContaining('0550123456')),
      findsNothing,
    );
  });

  testWidgets(
    'the session is saved encrypted and shown in the Privacy Shield',
    (tester) async {
      await pumpApp(tester);

      await sendMessage(tester, 'رقمي 0550123456');
      expect(
        storage.data.keys.where((k) => k.startsWith('session_')),
        hasLength(1),
      );

      await tester.tap(find.text('خصوصية'));
      await tester.pumpAndSettle();

      expect(find.text('آخر تأمل حقيقي'), findsOneWidget);
      expect(find.text('جلسة من جهازك، معروضة بشفافية.'), findsOneWidget);
      // Original (local) and redacted versions are both visible.
      expect(find.textContaining('0550123456'), findsOneWidget);
      expect(find.textContaining('[CONTACT_1]'), findsWidgets);
      // The storage here is not SyCore, so the label must not claim AES-GCM.
      expect(find.textContaining('AES-256-GCM Local Vault'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the Privacy Shield explains how to get a real session', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('خصوصية'));
    await tester.pumpAndSettle();

    expect(find.text('خصوصيتك تبدأ من هنا'), findsOneWidget);
    expect(find.textContaining('بعد أول تأمل'), findsOneWidget);
    expect(find.text('جلسة من جهازك، معروضة بشفافية.'), findsNothing);
  });

  testWidgets('a failing storage shows a notice but keeps the reply', (
    tester,
  ) async {
    await pumpApp(tester, reply: 'ما زلت هنا');
    storage.failWrites = true;

    await sendMessage(tester, 'رقمي 0550123456');

    expect(find.text('ما زلت هنا'), findsOneWidget);
    expect(
      find.text('تعذّر حفظ هذه الجلسة في التخزين المشفّر'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a crisis phrase gets a local notice and never reaches the engine',
    (tester) async {
      await pumpApp(tester);

      await sendMessage(tester, 'أفكر في الانتحار');

      expect(engine.receivedMessages, isEmpty);
      expect(find.text(DialoguePipeline.crisisNotice), findsOneWidget);
    },
  );
}
