# Implementation Plan: Flutter 3.50 Compatibility Bugfix

## Overview

خطة تنفيذ إصلاح D1..D7 الموصوفة في `bugfix.md` و `design.md`. القواعد العامة لكل المهام:

- لا تُعدَّل المحولات (`lib/src/core/infrastructure/adapters/`) ولا الـ ports ولا الـ entities، إلا حيث تُذكر المهمة ملفًا بعينه.
- لا تُطبع قيمة أي مفتاح أو محتوى `.env` في أي مخرجات أو ملفات. استخدم أنماط بحث تعيد أسماء الملفات فقط.
- لا تُنفَّذ `git commit` ولا `git push` ولا تُغيَّر إعدادات git في أي مهمة.
- التزم بالنطاق: لا إعادة هيكلة خارج الملفات المذكورة في المهمة.
- إن تعذّر تشغيل أمر (مثل واجهة رسومية)، أبلغ بذلك صراحةً ولا تدّعِ نجاحه.

---

## Tasks

- [ ] 1. استكشاف الحالة الحالية (Bug Condition Exploration) وأخذ لقطة أساس
  - نفّذ `cp -r lib /tmp/systep_baseline_lib` لحفظ لقطة قبل أي تعديل (لا تستخدم git)
  - شغّل `flutter analyze --no-pub` وسجّل النتيجة. المتوقع على الكود غير المصلَح: خطآن `argument_type_not_assignable` في `lib/main.dart:37` و `:38`
  - شغّل `flutter test --no-pub` وسجّل النتيجة. المتوقع: فشل ترجمة `test/widget_test.dart`
  - شغّل `grep -rln "package:flutter/material.dart" lib` ويُتوقع 9 ملفات هي الواردة في 1.2 من `bugfix.md`
  - شغّل `grep -n "^import '';" lib/src/core/infrastructure/config/service_locator.dart` ويُتوقع سطر واحد
  - تحقق أن `.gitignore` لا يحتوي `.env` وأن `pubspec.yaml` يحتوي `- .env` ضمن assets (اعرض أسطر القواعد فقط، ولا تفتح `.env`)
  - تحقق أن `grep -n "Future.delayed" lib/src/features/dialogue/presentation/screens/evening_tab_screen.dart` يجد الرد المزيّف، وأن `LICENSE` غير موجود وأن المجلد ليس مستودع git
  - هذه المهمة للقراءة والتسجيل فقط ولا تعدّل أي ملف في المشروع. النتيجة المتوقعة هي ظهور العيوب (وجود counterexamples هو النجاح هنا)
  - _Requirements: 1.1, 1.2, 1.3, 1.5, 1.6, 1.8, 1.9, 1.11, 1.13_

- [ ] 2. توحيد الاستيرادات على material_ui (D1)
  - في الملفات التسعة التالية استبدل السطر `import 'package:flutter/material.dart';` فقط بالسطر `import 'package:material_ui/material_ui.dart';` ولا تمسّ بقية الاستيرادات:
    - `lib/src/core/widgets/dialogue_bubble.dart`
    - `lib/src/core/widgets/privacy_indicator.dart`
    - `lib/src/core/widgets/redaction_badge.dart`
    - `lib/src/core/widgets/app_error_card.dart`
    - `lib/src/core/widgets/app_section_card.dart`
    - `lib/src/core/widgets/app_badge.dart`
    - `lib/src/core/design_system/theme/app_theme.dart`
    - `lib/src/core/design_system/theme/app_colors.dart`
    - `lib/src/core/design_system/constants/app_radius.dart`
  - نفّذ الاستبدال في الملفات التسعة كلها في تغيير واحد قبل تشغيل analyze، لأن `ThemeData` في الحزمتين نوعان مختلفان ولا يصح استبدال جزئي
  - شغّل `flutter analyze --no-pub` وتأكد أن خطأي `lib/main.dart:37-38` اختفيا وأن عدد الأخطاء 0
  - إن ظهر خطأ بسبب غياب رمز (مثل `@immutable`) في ملف معيّن فأضف `import 'package:flutter/foundation.dart';` في ذلك الملف فقط
  - تحقق أن `grep -rln "package:flutter/material.dart" lib` لا يعيد أي ملف، وأن لا ملف يستورد الحزمتين معًا
  - لا تغيّر قيم الألوان أو الـ radius أو الثيم عدديًا
  - _Requirements: 2.1, 2.2, 3.7, 3.8, 3.11_

- [ ] 3. حذف الاستيراد الفارغ من `service_locator.dart` (D2)
  - احذف السطر الذي يساوي حرفيًا `import '';` من `lib/src/core/infrastructure/config/service_locator.dart` (السطر 18 حاليًا؛ تحقق من المحتوى لا من رقم السطر قبل الحذف)
  - لا تعدّل أي سطر آخر في الملف، ولا تحذف الاستيرادات غير المستخدمة الأخرى
  - تحقق أن `grep -n "^import '';" lib/src/core/infrastructure/config/service_locator.dart` لا يعيد شيئًا، وأن `flutter analyze --no-pub` لا يزيد عدد الأخطاء
  - _Requirements: 2.3, 3.4_

- [ ] 4. تأمين `.env` وتخفيف الاعتماد عليه (D4)
  - أضف `.env` و `.env.*` إلى `.gitignore` مع استثناء `!.env.example`، وتأكد أن `.kiro` غير مذكور في `.gitignore`
  - احذف السطر `- .env` من قسم assets في `pubspec.yaml` وأبقِ `assets/localization/` و `assets/images/`
  - أنشئ `.env.example` في الجذر بمحتوى placeholders فقط: `SYCORE_SERVER_URL=http://127.0.0.1:8787` و `GEMINI_API_KEY=your_gemini_api_key_here`. لا تنسخ أي قيمة من `.env` الحقيقي ولا تفتحه
  - في `lib/main.dart` اجعل تحميل dotenv اختياريًا وغير قاتل: `dotenv.load(fileName: '.env', isOptional: true)` داخل `try/catch`، ويبقى قبل `setupServiceLocator`
  - احذف `_initializeApp()` واستدعاءها واستيراد `flutter_dotenv` واستيراد `foundation.dart` (إن أصبح غير مستخدم) من `lib/src/app/boot/app_bootstrap.dart`، ليبقى تحميل dotenv في نقطة واحدة
  - تحقق بـ grep أن `provider` غير مستورد في `lib/` أو `test/`، وإن كان كذلك فاحذفه من `pubspec.yaml` ثم شغّل `flutter pub get`. أبقِ `flutter_localizations`
  - ملاحظة: المؤلف هو من يُبطل مفتاح Gemini الحالي يدويًا (انظر قائمة المؤلف اليدوية). لا تكتب أي قيمة مفتاح في أي ملف
  - _Requirements: 2.6, 2.7, 2.8, 2.9, 3.4, 4.3, 4.5, 4.7_

- [ ] 5. Checkpoint - تحقق بعد الإصلاحات الأساسية
  - شغّل `flutter analyze --no-pub` وتأكد أن عدد الأخطاء 0
  - أعد تشغيل فحوصات grep في المهمة 1 وتأكد أن D1 و D2 زالا وأن `.env` مُتجاهَل وغائب عن assets
  - اسأل المؤلف إن ظهرت أسئلة قبل المتابعة

- [ ] 6. مخزن الإعدادات و `SettingsCubit` (D4، D5)
  - أنشئ `lib/src/core/infrastructure/config/settings_store.dart`: واجهة `SettingsStore` (`String? read(String key)` و `Future<void> write(String key, String? value)`) مع `HiveSettingsStore` (يستخدم الصندوق المفتوح `systep_settings`، ويعمل على الذاكرة إن لم يكن مفتوحًا) و `MemorySettingsStore` للاختبارات
  - أنشئ `lib/src/core/infrastructure/config/settings_repository.dart`: `resolveGeminiKey()` و `resolveSycoreUrl()` بالأولوية: القيمة المحفوظة ثم dotenv (إن `isInitialized`) ثم الافتراضي (`null` للمفتاح و `http://127.0.0.1:8787` للرابط). مفاتيح التخزين: `gemini_api_key` و `sycore_server_url` و `language_code` و `theme_mode`. أضف `activeSycoreUrl` وهو قيمة تُثبَّت مرة واحدة عند الإقلاع
  - أنشئ `lib/src/app/settings/settings_cubit.dart`: `SettingsCubit extends Cubit<AppSettings>` و `AppSettings` كائن غير قابل للتغيير (بدون freezed) يحمل `languageCode` و `themeMode` و `sycoreServerUrl` و `hasGeminiKey` و `restartRequired`، مع `==` و `hashCode` و `copyWith` يدويًا. الافتراضيات: `ar` و `ThemeMode.system`. لا يوضع المفتاح في الحالة ولا في أي log
  - في `service_locator.dart` استخرج دالة `buildDialogueEngine(...)` (مفتاح موجود فيُنشأ `GeminiDialogueAdapter` وعند الغياب أو الفشل `LocalDialogueEngine`)، وأزل قراءة `gemini_api_key` من الـ vault لأن لا أحد يكتبه، وسجّل `SettingsCubit` قبل اختيار المحرك، ومرّر `serverUrl` إلى `SyCoreVaultAdapter` عبر مُنشئه الموجود
  - عند حفظ مفتاح جديد يستدعي `SettingsCubit` رد نداء `onGeminiKeyChanged` (يُحقن من الـ locator) يقوم بـ `unregister<DialogueEnginePort>()` ثم `registerSingleton` بمحرك جديد
  - استبدل قراءات `SYCORE_SERVER_URL` من dotenv في `lib/src/features/privacy/logic/cubit/privacy_cubit.dart` و `lib/src/features/privacy/presentation/screens/privacy_shield_tab_screen.dart` بـ `SettingsRepository.activeSycoreUrl`، وأزل أي قراءة مباشرة لـ `dotenv.env`
  - في `lib/main.dart` اجعل `MyApp` يلتف بـ `BlocBuilder<SettingsCubit, AppSettings>` ويأخذ `locale: Locale(s.languageCode)` و `themeMode: s.themeMode`، مع `BlocProvider.value(value: getIt<SettingsCubit>())` داخل `ScreenUtilInit`. أبقِ بقية الحقول كما هي وأبقِ `GlobalMaterialLocalizations.delegates`
  - تغيير رابط SyCore يُحفظ ويضبط `restartRequired` ولا يُعاد تهيئة الـ vault
  - تحقق: `flutter analyze --no-pub` بدون أخطاء
  - _Requirements: 2.7, 2.10, 3.4, 3.5, 3.9, 3.10, 3.13, 3.14, 3.15_

- [ ] 7. AppBar وإعدادات التطبيق في `AppBootstrap` (D5)
  - في `lib/src/app/boot/app_bootstrap.dart` أضف `appBar: AppBar(...)` مع ثلاثة `IconButton` لكل منها `tooltip`: تبديل اللغة (يعرض اللغة الهدف AR/EN ويستدعي `toggleLanguage()`)، وتبديل الوضع الفاتح/الداكن (الأيقونة حسب `Theme.of(context).brightness` ويحفظ `light` أو `dark` صراحةً)، وفتح نافذة الإعدادات
  - أنشئ `lib/src/app/settings/settings_dialog.dart` بعناصر material_ui فقط (`AlertDialog` و `Form` و `TextFormField` و `TextButton` و `FilledButton`):
    - حقل `GEMINI_API_KEY` بـ `obscureText: true` مع زر إظهار/إخفاء، ولا يُملأ بالمفتاح المحفوظ بل يعرض "مفتاح محفوظ" عندما `hasGeminiKey`، والحقل الفارغ يعني بدون تغيير، وزر منفصل "حذف المفتاح"
    - حقل `SYCORE_SERVER_URL` مع validator يقبل `Uri.tryParse` ناجحًا بـ scheme من {`http`, `https`} و host غير فارغ، والحقل الفارغ يعيد الافتراضي، ورسالة "يسري بعد إعادة تشغيل التطبيق" عند التغيير
    - زرا حفظ (يتحقق من `validate()` ويُعطَّل أثناء الحفظ) وإلغاء (لا يغيّر شيئًا)، ونص ثابت يوضح أن المفتاح يُخزَّن محليًا على الجهاز بدون تشفير
  - أبقِ `BottomNavigationBar` كما هو بدون أي بديل مخصص
  - تبويبة Privacy تحتوي `SliverAppBar` خاصًا بها: تحقق من ظهور شريطين وعالج التكرار بأقل تغيير ممكن (مثل إزالة `SliverAppBar` المكرر)، وأبلغ بالقرار
  - تحقق: `flutter analyze --no-pub` بدون أخطاء
  - _Requirements: 2.5, 2.10, 3.9, 3.10_

- [ ] 8. `DialoguePipeline` وربط شاشة المساء به (D6)
  - أنشئ `lib/src/features/dialogue/logic/dialogue_pipeline.dart` كصنف Dart نقي: `DialoguePipeline({required PrivacyGuardPort guard, required DialogueEnginePort Function() engine})` مع `Future<PipelineResult> send(String rawText, List<DialogueMessage> redactedHistory)`، والنتيجة إما `PipelineReply` أو `PipelineCrisis` أو `PipelineFailure`
  - الخوارزمية تفشل مغلقة (fail-closed): (1) `guard.redactSensitiveData(rawText)` وإن رمت فـ `PipelineFailure(redaction)` ولا يُستدعى المحرك. (2) `guard.detectCrisisIndicators(rawText)` وإن وُجد مؤشر فـ `PipelineCrisis` برسالة محلية ثابتة بدون استدعاء المحرك. (3) `engine().generateResponse(map.redacted, redactedHistory)` وهو الاستدعاء الوحيد للمحرك، وإن رمى فـ `PipelineFailure(engine)`. (4) `PipelineReply(reply, map.redacted)`
  - `redactedHistory` يحمل `content` المحجوب فقط. النص الخام لا يغادر ذاكرة الـ State المخصصة لعرض الفقاعات. لا تسجّل `rawText` ولا `CrisisIndicator.detectedText` ولا تضعهما في سلاسل نصية
  - لا تعرض رسالة أي استثناء للمستخدم؛ استخدم رسائل عربية ثابتة (مثل "تعذّر إنشاء رد الآن. حاول مرة أخرى بعد قليل.")
  - في `lib/src/features/dialogue/presentation/screens/evening_tab_screen.dart` أزل `Future.delayed` والرد المزيّف، وحلّ `DialoguePipeline` من `getIt` (مع وسيط اختياري في المُنشئ للاختبار)، وتجاهل الإرسال إن كان `_isLoading` أو كان النص فارغًا بعد `trim()`، وأضف فقاعة مساعد بالرسالة الثابتة عند `PipelineFailure` أو `PipelineCrisis` وأنهِ حالة التحميل. سجّل `DialoguePipeline` في `service_locator.dart` بحيث يحل المحرك كسولاً `() => getIt<DialogueEnginePort>()`
  - لا تستخدم `DialogueMessage.toString()` في أي سجل (يرمي `RangeError` للنصوص القصيرة)
  - تحقق: `flutter analyze --no-pub` بدون أخطاء، و `grep -n "Future.delayed" lib/src/features/dialogue/presentation/screens/evening_tab_screen.dart` لا يعيد الرد المزيّف
  - _Requirements: 2.11, 3.3, 3.14, 3.15_

- [ ] 9. الاختبارات
  - [ ] 9.1 اختبار وحدة لـ `DialoguePipeline` بـ fake ports: يتحقق أن `redactSensitiveData` يُستدعى قبل `generateResponse`، وأن `generateResponse` يستقبل `RedactionMap.redacted` فقط وأن سجل المحادثة المُمرَّر لا يحتوي النص الخام، وأن رمي الحاجب يمنع استدعاء المحرك، وأن رمي المحرك يعيد `PipelineFailure`، وأن مؤشر الأزمة يمنع استدعاء المحرك
    - الملف: `test/features/dialogue/dialogue_pipeline_test.dart`
    - _Requirements: 2.11, 3.13_
  - [ ] 9.2 تحديث `test/widget_test.dart`: وفّر `ScreenUtilInit` و تسجيلات `GetIt` اللازمة (مخازن في الذاكرة و fake ports) و `BlocProvider` للإعدادات كما في `design.md`، ثم اضخّ `MyApp` وتأكد أن `tester.takeException()` يساوي null وأن `BottomNavigationBar` موجود وأن `Localizations.of<MaterialLocalizations>` غير null داخل `AppBootstrap`
    - _Requirements: 2.4, 2.5, 3.12_
  - [ ] 9.3 اختبار وحدة لـ `SettingsRepository` بـ `MemorySettingsStore`: أولوية المحفوظ ثم dotenv ثم الافتراضي، وعدم رمي استثناء عند غياب `.env`
    - _Requirements: 2.7, 3.9, 3.10_
  - شغّل `flutter test --no-pub` وتأكد أن الاختبارات تمر

- [ ] 10. LICENSE و README (D7)
  - أنشئ `LICENSE` في الجذر بنص MIT القياسي مع `Copyright (c) <YEAR> Nasreddine Loukriz` وخذ السنة من `date +%Y`
  - استبدل `README.md` الافتراضي بمحتوى يتضمن: وصف المشروع (SyStep: Zero-leak privacy habit tracker powered by Gemini AI) والمزايا، وتعليمات الإعداد (`flutter pub get` ثم إدخال `GEMINI_API_KEY` و `SYCORE_SERVER_URL` من نافذة الإعدادات بدل نسخ `.env`، ثم `flutter run -d linux`)، وكيف استُخدم Kiro (المواصفات تحت `.kiro/specs/` من requirements و design و tasks)، ونظرة على البنية (Clean Architecture و BLoC و Ports & Adapters)، والترخيص MIT
  - أضف قسم "Pre-existing code disclosure": حزمتا `sycore_guard` (`NasreddineLoukriz/sycore_guard`) و `sycore_client` (`NasreddineLoukriz/SyCore`، المسار `packages/sycore_client`) من حساب المؤلف، وإلهام البنية ونظام التصميم من مشروع المؤلف elfulk
  - أضف قسم "Known limitations": الحجب مبني على أنماط regex مبسّطة ولا يلتقط الأسماء العربية، و `LocalFallbackVaultAdapter` غير آمن تشفيريًا حسب تعليقاته، ومفتاح Gemini يُخزَّن محليًا بدون تشفير
  - لا تذكر في README أي عدد مهام أو نسبة إنجاز، ولا أي ادعاء غير متحقق منه (مثل نجاح اتصال SyCore أو دعم منصات لم تُجرَّب). لا تذكر أمر `build_runner` إلا إن شُغّل فعلاً ونجح
  - تحقق أن `LICENSE` و `README.md` موجودان وأن README لا يحتوي أي قيمة مفتاح
  - _Requirements: 2.13, 2.14, 4.1, 4.2, 4.4_

- [ ] 11. تصحيح مواصفة `systep` الأصلية (المهمتان 21 و 28)
  - في `.kiro/specs/systep/tasks.md` غيّر علامة المهمة `21. Implement crisis detection UI flow` من `[x]` إلى `[ ]` وأضف تحتها سطر ملاحظة: لا توجد شاشة `support_card_screen.dart`، ولا يوجد مسار UI لبطاقة الدعم؛ المسار الحالي رسالة محلية ثابتة داخل `DialoguePipeline`
  - غيّر علامة المهمة `28. Add LICENSE and final project cleanup` إلى `[ ]` أولًا ثم، إن كانت المهمة 10 من هذه المواصفة قد أُنجزت وأُنشئ `LICENSE`، أضف ملاحظة أن بند LICENSE أُنجز عبر المواصفة `flutter-350-compatibility`، وأن بند "copyright notices في كل ملف مصدر" لم يُنفَّذ
  - لا تعدّل أي مهمة أخرى في ذلك الملف
  - تحقق بقراءة الملف أن ما عدا هاتين المهمتين لم يتغير
  - _Requirements: 1.11_

- [ ] 12. Checkpoint نهائي - التحقق الشامل
  - `flutter analyze --no-pub`: 0 أخطاء. أبلغ عن عدد الملاحظات المتبقية (info/warning) دون ادعاء أنها صفر
  - `flutter test --no-pub`: كل الاختبارات تمر
  - فحوصات grep: لا `package:flutter/material.dart` تحت `lib/`، ولا `import '';`، ولا `dotenv.env[` خارج `SettingsRepository`
  - `grep -n "\.env" .gitignore pubspec.yaml`: `.env` في `.gitignore` وغائب عن assets، و `.env.example` موجود وفيه placeholders فقط، و`.kiro` غير مذكور في `.gitignore`
  - تحقق أن `LICENSE` و `README.md` موجودان وأن `git grep`/`grep -rlE "AIza[0-9A-Za-z_-]{20,}" . --exclude-dir=build --exclude-dir=.dart_tool` لا يعيد أسماء ملفات (اطبع أسماء الملفات فقط، لا القيم)
  - حاول `flutter run -d linux` للتحقق من التبويبات الثلاثة واختبار الكتابة في حقل الإدخال ونافذة الإعدادات وتبديل اللغة والوضع، فقط إن توفرت بيئة رسومية. إن لم تتوفر فأبلغ صراحةً أن التحقق اليدوي لم يُنفَّذ
  - لا تنفّذ git init ولا commit ولا push؛ هذه من خطوات المؤلف
  - اسأل المؤلف إن ظهرت أسئلة

---

## Manual author checklist

هذه الخطوات للمؤلف وحده ولا يُنفّذها الـ agent. الموعد النهائي: الجمعة 4 ديسمبر، الساعة 2:00 PM PT، بدون تمديد، ويُقفل المشروع عند الموعد. لا تعدّل المستودع ولا الفيديو ولا المواد المرتبطة بعد الموعد.

1. إبطال مفتاح Gemini الحالي (ظهر في محادثة) وإنشاء مفتاح جديد، وإدخاله من نافذة الإعدادات فقط.
2. `git init -b main` ثم `git check-ignore -v .env` (يجب أن يطبع القاعدة) و `git check-ignore -v .kiro` (يجب ألا يطبع شيئًا)، ومراجعة `git add -n .` للتأكد من غياب `.env` و `build/` و `.dart_tool/` ووجود `.kiro/` و `lib/` و `LICENSE` و `.env.example`، ثم أول commit.
3. إنشاء مستودع GitHub عام ورفع المشروع، وإظهار ترخيص MIT في قسم About.
4. التأكد من أن المشروع بدأ في أو بعد 30 أكتوبر (المشاريع الجديدة فقط مؤهلة)، والإفصاح عن الكود السابق في نموذج التسليم.
5. تسجيل فيديو أقل من 3 دقائق يُظهر التطبيق يعمل على الجهاز المقصود، بدون موسيقى أو علامات تجارية بلا حقوق، ورفعه علنيًا على YouTube مبكرًا لأن الرفع قد يستغرق ساعات.
6. تعبئة نموذج Devpost: رابط التطبيق العامل أو بيانات الدخول وخطوات الاختبار إن كان خاصًا، الفئة والجوائز الإضافية، وصف كيفية استخدام Kiro.
7. التأكد من أن كل أعضاء الفريق قبلوا دعواتهم.
8. إعادة قراءة القواعد الرسمية (Official Rules)، ومراجعة المشروع بعين صديق.

---

## Notes

- المهام تُنفَّذ بالترتيب. المهمة 2 تُنفَّذ كاملة قبل تشغيل `flutter analyze`، لأن `ThemeData` في الحزمتين نوعان مختلفان.
- حتى تُنجَز المهمة 9.2 يفشل `flutter test` في الترجمة، وهذا متوقع ولا يُعدّ فشلًا في المهام 2 إلى 8.
- بعد حذف `.env` من assets تصبح طبقة dotenv فارغة (يقرأ `flutter_dotenv` من `rootBundle` فقط)، فمصدر القيم الفعلي هو الإعدادات المحفوظة من نافذة الإعدادات.
- لغة الواجهة: نصوص التطبيق عربية ثابتة في الكود؛ تبديل AR/EN يغيّر الاتجاه ونصوص Material فقط. تعريب نصوص التطبيق خارج نطاق هذا الإصلاح.
- بنود "needs verification" في `design.md` (القسم الأخير) تُحسم أثناء التنفيذ والتشغيل، ويُبلَّغ عن نتيجة كل منها.
- ملفات التوثيق المولّدة سابقًا في جذر المشروع تبقى كما هي بقرار المؤلف.
