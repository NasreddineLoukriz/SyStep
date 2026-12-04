# Flutter 3.50 Compatibility Bugfix Design

## Overview

يعالج هذا التصميم سبعة أصناف من العيوب في مشروع SyStep (D1 إلى D7) وردت في `bugfix.md`:

1. خلط `package:flutter/material.dart` مع `package:material_ui/material_ui.dart`.
2. استيراد فارغ `import '';` في `service_locator.dart`.
3. التحقق من MaterialLocalizations بتشغيل فعلي.
4. إعدادات وأسرار (`.env`) غير آمنة.
5. غياب AppBar وتبديل اللغة والوضع ونافذة الإعدادات.
6. شاشة المساء تستخدم رداً مزيفاً بدل خط المعالجة الحقيقي.
7. نقص عناصر التسليم (LICENSE، README، git).

الاستراتيجية: تغييرات صغيرة وموجّهة. لا تُعدَّل المحولات (`lib/src/core/infrastructure/adapters/`) ولا الـ ports ولا الـ entities. تُضاف ثلاثة مكوّنات جديدة فقط: مخزن إعدادات، `SettingsCubit`، و`DialoguePipeline`.

## Glossary

- **Bug_Condition (C)**: الشرط الذي يُظهر أحد العيوب D1..D7.
- **Property (P)**: السلوك الصحيح المطلوب عند تحقق C.
- **Preservation**: السلوك الحالي الذي يجب ألا يتغير (القسم 3 في `bugfix.md`).
- **Zero-leak invariant**: النص الخام للمستخدم لا يصل إلى `DialogueEnginePort` ولا إلى الشبكة؛ المحرك يستقبل `RedactionMap.redacted` فقط.
- **`PrivacyGuardPort`**: في `lib/src/core/domain/ports/privacy_guard_port.dart`. الدوال الفعلية: `redactSensitiveData(String)`، `detectCrisisIndicators(String)`، `rehydrateSensitiveData(String, RedactionMap)`.
- **`DialogueEnginePort`**: في `.../dialogue_engine_port.dart`. الدوال الفعلية: `generateResponse(String userMessage, List<DialogueMessage> conversationHistory)`، `saveDialogue`، `getDialogues`، `getDialogue`، `deleteDialogue`.
- **`EncryptedStoragePort`**: الدوال الفعلية: `initialize`، `storeEncrypted`، `retrieveDecrypted`، `getEncryptedBytes`، `storeMasterKey`، `getMasterKey`، `getAllKeys`، `delete`، `exists`، `clear`.
- **`systep_settings`**: صندوق Hive مفتوح مسبقاً في `initializeHive()` ولا يستخدمه أي كود حالياً (تحقق بـ grep).
- **`SettingsRepository`** (جديد): يحسم قيم الإعدادات بالأولوية: القيمة المحفوظة ثم dotenv ثم الافتراضي.
- **`SettingsCubit`** (جديد): حالة التطبيق العامة (اللغة، الوضع، حالة الإعدادات).
- **`DialoguePipeline`** (جديد): ينفّذ المسار: حجب ثم محرك الحوار.

## Bug Details

### حقائق تم التحقق منها أثناء إعداد التصميم (2026-12-02)

| الحقيقة | الدليل |
|---|---|
| Flutter 3.50.1 و Dart 3.14.0 | `flutter --version` |
| `package:flutter/material.dart` موسوم `@Deprecated` ويحيل إلى `material_ui` | `~/flutter/packages/flutter/lib/material.dart` |
| يوجد صنفان منفصلان باسم `ThemeData`: واحد في `flutter/src/material/theme_data.dart` وآخر في `material_ui-1.11.1/lib/src/theme_data.dart` | grep لـ `class ThemeData` |
| **`flutter analyze` يعطي حالياً خطأين** (`argument_type_not_assignable` في `lib/main.dart:37` و`:38`)، وإجمالي 34 ملاحظة | تشغيل `flutter analyze --no-pub` |
| **`flutter test` يفشل في الترجمة** لأن `test/widget_test.dart` يستورد `main.dart` | تشغيل `flutter test --no-pub` |
| `import '';` يظهر كتحذير `unused_import` في `service_locator.dart:18` وليس كخطأ | مخرجات analyze |
| لا يستورد أي ملف الحزمتين معاً (9 ملفات flutter فقط، 8 ملفات material_ui فقط) | grep |
| لا يوجد `package:flutter_localizations` ولا `package:provider` في `lib/` أو `test/` | grep |
| `GlobalMaterialLocalizations.delegates` في material_ui 1.11.1 = Cupertino + Material + Widgets | `global_material_localizations.dart:674` |
| `flutter_dotenv 5.2.1` يقرأ الملف عبر `rootBundle` فقط. `dotenv.env` يرمي `NotInitializedError` إن فشل `load`. `load` يدعم `isOptional: true` | `dotenv.dart` في pub-cache |
| `GeminiDialogueAdapter` يضع `msg.content` من كل رسالة في السجل ويرسل `userMessage` كما هو. الحجب مسؤولية المستدعي | `gemini_dialogue_adapter.dart` |
| `SycoreGuardAdapter` يصرّح في تعليقاته أنه تنفيذ مبسّط يعتمد على أنماط regex. نمط `person` يلتقط الأسماء اللاتينية فقط | `sycore_guard_adapter.dart` |
| `detectCrisisIndicators` موجود في `PrivacyGuardPort` وفي `SycoreGuardAdapter`. لا توجد شاشة UI لبطاقة الدعم (لا استخدام لـ `SupportCard` خارج entities) | grep |
| `SyCoreVaultAdapter` ينشئ `userId` جديداً في كل تشغيل (`systep_<timestamp>`) ويحتفظ بـ cache في الذاكرة. `LocalFallbackVaultAdapter` يستخدم base64 مع مفتاح رئيسي مخزّن في نفس الصندوق (تعليقاته تقول إنه غير آمن) | قراءة المحولين |
| لا أحد يكتب المفتاح `gemini_api_key` في الـ vault. القراءة الحالية في `service_locator` بلا كاتب | grep |
| `DialogueCubit._dialogueEngine` غير مستخدم (تحذير `unused_field`). حالات `DialogueState` عبارة عن freezed ومبنية حول الجلسات | `dialogue_state.dart` |
| لا يوجد استخدام لـ `BlocProvider` أو `BlocBuilder` في `lib/`. الشاشات تستخدم `getIt` مباشرة أو لا شيء | grep |
| `tasks.md` للمواصفة `systep`: 29 مهمة مرقّمة. المهمة 28 (إنشاء LICENSE) معلَّمة منجزة رغم عدم وجود `LICENSE`. المهمة 21 (واجهة الأزمة) معلَّمة منجزة رغم عدم وجود شاشة لها | قراءة `tasks.md` + `ls` |
| لا يوجد في شجرة العمل (بما فيها `.env` و`build/`) نمط مفتاح Google `AIza...` | `grep -rlE` (لم تُطبع أي قيمة). هذا لا يثبت أن `.env` الحالي خالٍ من سر، فالفحص اليدوي ما زال مطلوباً |
| التاريخ في النظام 2026-12-02 (يُستخدم سنة LICENSE) و git 2.56.1 متوفر | `date`، `git --version` |

**تنبيه تناقض**: مقدمة `bugfix.md` تقول إن `flutter analyze` أعاد 0 أخطاء وإن الترجمة لا تفشل. هذا غير صحيح في الحالة الحالية. عدم التوافق في `ThemeData` يكسر الترجمة فعلاً. يُنصح بتحديث المقدمة، ولا يغيّر ذلك أي سلوك مطلوب هنا.

### Bug Condition

يتحقق الشرط عند أي من الحالات التالية. كل دالة تعرّف صنفاً واحداً من العيوب.

**Formal Specification:**
```
FUNCTION isBugCondition(X)
  INPUT: X of type ProjectState | UserInteraction
  OUTPUT: boolean
  RETURN D1(X) OR D2(X) OR D3(X) OR D4(X) OR D5(X) OR D6(X) OR D7(X)
END FUNCTION

FUNCTION D1(X)   // خلط Material (1.1, 1.2)
  RETURN X.kind = SourceFile AND X.path UNDER 'lib/'
         AND 'package:flutter/material.dart' IN X.imports
END FUNCTION

FUNCTION D2(X)   // استيراد فارغ (1.3)
  RETURN X.kind = SourceFile AND X.path ENDS_WITH 'service_locator.dart'
         AND "import '';" IN X.lines
END FUNCTION

FUNCTION D3(X)   // بند تحقق وليس عيباً مؤكداً (1.4)
  RETURN X.kind = AppRun
         AND NOT runtimeCheckPassed(X)   // لا استثناء "No MaterialLocalizations found"
END FUNCTION

FUNCTION D4(X)   // الأسرار (1.5, 1.6)
  RETURN ( X.kind = RepoSnapshot
           AND ( NOT ignores(X.gitignore, '.env')
                 OR '.env' IN X.pubspec.assets
                 OR NOT fileExists('.env.example') ) )
      OR ( X.kind = Startup AND dotenvFileMissing(X) AND NOT appStarts(X) )
END FUNCTION

FUNCTION D5(X)   // وظائف الواجهة (1.8)
  RETURN X.kind = RenderOf(AppBootstrap)
         AND ( NOT hasAppBar(X) OR NOT hasLanguageToggle(X)
               OR NOT hasThemeToggle(X) OR NOT hasSettingsDialog(X) )
END FUNCTION

FUNCTION D6(X)   // خط المعالجة (1.9)
  RETURN X.kind = SendMessage(rawText)
         AND NOT ( redactBefore(engineCall(X)) AND engineInput(X) = redacted(rawText) )
END FUNCTION

FUNCTION D7(X)   // التسليم (1.11 - 1.13)
  RETURN X.kind = RepoSnapshot
         AND ( NOT fileExists('LICENSE') OR isGenericReadme(X.readme)
               OR NOT isGitRepo(X) OR ignores(X.gitignore, '.kiro') )
END FUNCTION
```

### Examples

- D1: `main.dart` يمرر `buildLightTheme()` (نوع `ThemeData` من flutter) إلى `MaterialApp` من material_ui فيفشل الترجمة. المتوقع: بناء ناجح.
- D1 (تحقق runtime، فرضية): `dialogue_bubble.dart` يستدعي `Theme.of(context)` من flutter بينما يوفّر `MaterialApp` من material_ui الـ `Theme` الخاص به. قد يُقرأ الثيم الافتراضي بدل ثيم التطبيق. لا تُعتمد هذه الفرضية بدون تشغيل.
- D2: السطر 18 في `service_locator.dart` هو `import '';`.
- D4: `.gitignore` الحالي لا يحتوي `.env`، و`pubspec.yaml` يعرّفه asset. وبعد إزالته من assets يصبح `dotenv.load` يفشل بـ `FileNotFoundError` دائماً، وأي قراءة لاحقة لـ `dotenv.env[...]` تفشل بـ `NotInitializedError`. هذا يحدث في `privacy_cubit.dart` و`privacy_shield_tab_screen.dart` (حيث `_serverUrl` متغير `late` يُقرأ في `build`).
- D5: `AppBootstrap` يبني `Scaffold` بدون `appBar`، و`MyApp` يثبّت `Locale('ar')` و`ThemeMode.system`.
- D6: إرسال "اسمي Ahmed ورقمي 0550123456" يعيد بعد 1500ms الرد المزيّف نفسه، دون استدعاء `PrivacyGuardPort` أو `DialogueEnginePort`.
- حالة حدية: الـ `.env` غائب. المتوقع: التطبيق يبدأ بالقيم الافتراضية بدون استثناء.

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**
- المحولات والـ ports والـ entities لا تُعدَّل (3.3، 3.5، 3.6، 3.14، 3.15).
- ترتيب تسجيل الخدمات في `service_locator` وأسماء صناديق Hive (3.4، 3.5). الإعدادات تُخزَّن في الصندوق القائم `systep_settings` ولا يُضاف صندوق جديد.
- قيم الثيمات والألوان والـ radius تبقى كما هي عددياً (3.7، 3.8).
- اللغة الافتراضية `ar` واتجاه RTL، والوضع الافتراضي `ThemeMode.system` عند عدم وجود إعداد محفوظ (3.9، 3.10).
- `main.dart` يبقى على `material_ui` فقط ومع `GlobalMaterialLocalizations.delegates` (3.12). `BottomNavigationBar` يبقى كما هو.
- ملفات material_ui الثمانية الحالية لا تُعدَّل بدون لزوم (3.11).

**Scope:**
كل مدخل لا يخص D1..D7 لا يتأثر: ميزات Steps و Privacy Shield، والرجوع إلى `LocalFallbackVaultAdapter` عند فشل SyCore، والرجوع إلى `LocalDialogueEngine` عند غياب مفتاح Gemini.

## Hypothesized Root Cause

1. **ترحيل Flutter 3.47 إلى 3.50**: `package:flutter/material.dart` أصبح deprecated، وصار `ThemeData` وبقية أصناف Material موجودة في نسختين متباينتين. تسعة ملفات لم تُرحَّل. (مؤكد بالنسبة للتعارض في `main.dart`، وفرضية بالنسبة لقراءة `Theme.of`.)
2. **تحرير يدوي ناقص**: سطر `import '';` بقي في `service_locator.dart` ويظهر كتحذير فقط.
3. **تحميل `.env` كـ asset**: يضمّن الملف داخل الحزمة، والحماية غائبة في `.gitignore`. وكل مستهلكي `dotenv.env` يفترضون أن `load` نجح.
4. **غياب حالة عامة وإعدادات**: `MyApp` هو `StatelessWidget` بقيم ثابتة، ولا طبقة إعدادات مقروءة وقت التشغيل.
5. **شاشة مساء نموذج أولي**: `evening_tab_screen.dart` لا تعرف `PrivacyGuardPort` ولا `DialogueEnginePort`. و`DialogueCubit` لا يحجب ولا يستدعي المحرك (`_dialogueEngine` غير مستخدم).
6. **مسار التسليم لم يُنفَّذ**: المهمة 28 معلَّمة منجزة بلا `LICENSE`.

## Correctness Properties

Property 1: Bug Condition - Flutter 3.50 compatibility, secrets, app features, and zero-leak pipeline

_For any_ input where the bug condition holds (isBugCondition returns true), the fixed project SHALL satisfy the matching expected behavior: (a) no file under `lib/` imports `package:flutter/material.dart`, and `flutter analyze` reports 0 errors; (b) `service_locator.dart` contains no `import '';`; (c) pumping `MyApp` with the real localization setup finds the `BottomNavigationBar` with no exception and no "No MaterialLocalizations found"; (d) `.env` is git-ignored, absent from pubspec assets, `.env.example` holds placeholders only, and startup succeeds without `.env`; (e) `AppBootstrap` shows an AppBar with language toggle, theme toggle, and a settings dialog whose saved values persist; (f) for any raw text sent from the Evening tab, `PrivacyGuardPort.redactSensitiveData` runs first and `DialogueEnginePort.generateResponse` receives only `RedactionMap.redacted` and a history containing only redacted content, with loading, error, and fallback states shown; (g) `LICENSE`, `README.md`, a git repository, and a `.gitignore` that does not ignore `.kiro` all exist.

**Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.13, 2.14, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7**

Property 2: Preservation - Unaffected behavior

_For any_ input where the bug condition does NOT hold (isBugCondition returns false), the fixed project SHALL produce the same result as the original: adapters, ports, and entities are byte-identical, theme values are numerically identical, default locale and theme mode are unchanged, Hive box names are unchanged, and fallbacks to `LocalFallbackVaultAdapter` and `LocalDialogueEngine` still apply.

**Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8, 3.9, 3.10, 3.11, 3.12, 3.13, 3.14, 3.15**

## Fix Implementation

### Changes Required

#### W1: توحيد الاستيرادات (D1)

**الملفات** (التسعة في 1.2): `dialogue_bubble.dart`، `privacy_indicator.dart`، `redaction_badge.dart`، `app_theme.dart`، `app_colors.dart`، `app_radius.dart`، `app_error_card.dart`، `app_section_card.dart`، `app_badge.dart`.

1. **خطوة التحقق من توافق ThemeData (نتيجتها معروفة)**: النوعان مختلفان (انظر الحقائق). الاستنتاج: لا يصح استبدال جزئي. يجب تغيير `app_theme.dart` و`app_colors.dart` والملفات السبعة الأخرى في تغيير واحد. بعد التغيير يُتحقق بـ `flutter analyze` أن خطأي `main.dart:37-38` اختفيا.
2. **الاستبدال**: السطر `import 'package:flutter/material.dart';` فقط يصبح `import 'package:material_ui/material_ui.dart';` في الملفات التسعة. لا تُمس بقية الاستيرادات. `app_radius.dart` لا يستخدم الاستيراد أصلاً (تحذير `unused_import`)؛ يُستبدل مثل غيره للحفاظ على قاعدة الـ grep، وحذفه اختياري.
3. **فحص الاستيراد المزدوج**: grep الحالي يثبت أن أي ملف لا يستورد الحزمتين معاً. يُكرَّر الفحص بعد التعديل.
4. **pubspec**: `provider` غير مستخدم (grep) ويُحذف. `flutter_localizations` غير مستورد مباشرة في `lib/` لكنه يبقى: `flutter: generate: true` مفعّل وlocalization sdk dependency شائعة، وحذفه خطوة اختيارية تحتاج `flutter pub get` وanalyze وإعادة اختبار. يُذكر ذلك كملاحظة (needs verification).
5. **الأعراض المحتملة**: إن ظهر خطأ على `@immutable` أو ما يشبهه بعد الاستبدال فالسبب غياب export. يُعالج بإضافة `import 'package:flutter/foundation.dart';` في الملف المعني. (needs verification، احتمال منخفض لأن ملفات material_ui الأخرى تستخدم الأنماط نفسها.)

#### W2: `service_locator.dart` (D2)

حذف السطر الذي يساوي حرفياً `import '';` (السطر 18 حالياً؛ يُتحقق من المحتوى لا من رقم السطر قبل الحذف). بقية الاستيرادات غير المستخدمة (`flutter_bloc`، `design_system/index.dart`) خارج النطاق، ولا تُعدَّل إلا إن أبلغ analyze عن خطأ.

#### W3: MaterialLocalizations (D3)

- `main.dart` صحيح: يستورد `material_ui` فقط، ولا `flutter_localizations`، ويستخدم `GlobalMaterialLocalizations.delegates` المصدَّر من material_ui. لا تغيير على الاستيرادات أو الـ delegates.
- `BottomNavigationBar` في `app_bootstrap.dart` يبقى. لا بديل مخصصاً.
- **الفحص وقت التشغيل**: (1) اختبار widget (انظر Testing Strategy) يتأكد من `tester.takeException() == null`، وأن `Localizations.of<MaterialLocalizations>(context, MaterialLocalizations)` غير null داخل `AppBootstrap`؛ (2) تشغيل Linux يدوي ومراقبة المخرجات لغياب `No MaterialLocalizations found`، مع كتابة نص في `TextField` الخاص بـ `input_field.dart`.

#### W4: الأسرار والإعدادات (D4)

1. **`.gitignore`**: إضافة `.env` و`.env.*` مع استثناء `!.env.example`. التأكد أن `.kiro` غير مذكور.
2. **`pubspec.yaml`**: حذف السطر `- .env` من assets. تبقى `assets/localization/` و`assets/images/`.
3. **`.env.example`** (placeholders فقط):
   ```
   SYCORE_SERVER_URL=http://127.0.0.1:8787
   GEMINI_API_KEY=your_gemini_api_key_here
   ```
4. **dotenv غير قاتل ومن نقطة واحدة**: يبقى التحميل في `main.dart` (قبل `setupServiceLocator` لأن الأخير يقرأ منه)، بالشكل `dotenv.load(fileName: '.env', isOptional: true)` داخل `try/catch`. يُحذف `_initializeApp()` واستيراد `flutter_dotenv` من `app_bootstrap.dart`، وكذلك `import 'package:flutter/foundation.dart'` هناك إن أصبح غير مستخدم. `isOptional: true` يضمن `isInitialized == true` فلا يرمي `dotenv.env[...]` بعدها.
5. **نتيجة مهمة (متحقق منها)**: بعد حذف `.env` من assets تصبح طبقة dotenv فارغة في كل البناءات، لأن `flutter_dotenv` يقرأ من `rootBundle` فقط. الطبقة تبقى في ترتيب الأولوية كما طُلب، لكن مصدر القيم الفعلي هو الإعدادات المحفوظة. وعليه فعبارة README "انسخ `.env.example` إلى `.env`" لا تعمل بحد ذاتها. يجب أن يصف README الإعداد عبر نافذة الإعدادات. (قرار للمؤلف: بديل `--dart-define-from-file=.env` مع `String.fromEnvironment` طبقةً إضافية؛ لا يُنفَّذ الآن.)
6. **أماكن قراءة dotenv الأخرى**: `privacy_cubit.dart` و`privacy_shield_tab_screen.dart` يقرآن `SYCORE_SERVER_URL`. يُستبدل ذلك بـ `SettingsRepository.activeSycoreUrl` (انظر أدناه). `sycore_vault_adapter.dart` لا يُعدَّل، بل يستقبل `serverUrl` من `service_locator` عبر مُنشئه الموجود (`SyCoreVaultAdapter({this.serverUrl})`).

**مخزن الإعدادات (قرار وتبرير)**

| الخيار | تقييم |
|---|---|
| `EncryptedStoragePort` | مرفوض لمفتاح Gemini. `SyCoreVaultAdapter` يحتاج الخادم ويعيد إنشاء `userId` في كل تشغيل مع cache بالذاكرة، فلا يضمن بقاء القيمة بعد إعادة التشغيل. `LocalFallbackVaultAdapter` يستخدم base64 مع مفتاح في الصندوق نفسه، أي تعتيم لا تشفير. وكلاهما غير متاح قبل اكتمال تهيئة الـ vault، بينما المفتاح مطلوب لاختيار المحرك. ولا كاتب حالياً لمفتاح `gemini_api_key` في الـ vault. |
| Hive `systep_settings` | **مُختار**. موجود ومفتوح، قراءة متزامنة عند الإقلاع، لا يعتمد على الشبكة. ضعفه: غير مشفّر على القرص. يُوثَّق ذلك في README ونص نافذة الإعدادات. |
| `flutter_secure_storage` | تحسين لاحق مقترح. يضيف تبعية جديدة ومتطلبات منصة (مثل libsecret على Linux) لم تُتحقق، وهذا غير مناسب قبل الموعد. |

**المكوّنات**
- `lib/src/core/infrastructure/config/settings_store.dart`: واجهة `SettingsStore` (`String? read(String key)`، `Future<void> write(String key, String? value)`). تنفيذان: `HiveSettingsStore` (يستخدم `Hive.box('systep_settings')` إن كان مفتوحاً، وإلا يعمل على الذاكرة لأن `initializeHive()` يبتلع الأخطاء) و`MemorySettingsStore` للاختبارات.
- `settings_repository.dart`: `String? resolveGeminiKey()` و`String resolveSycoreUrl()` بالأولوية: **محفوظ ثم `dotenv` (إن `isInitialized`) ثم الافتراضي** (`null` للمفتاح، `http://127.0.0.1:8787` للرابط). كما يوفّر `activeSycoreUrl` وهو قيمة تُثبَّت مرة واحدة عند الإقلاع. مفاتيح التخزين: `gemini_api_key`، `sycore_server_url`، `language_code`، `theme_mode`.
- لا يُكتب المفتاح في أي log. لا يُوضع في حالة `SettingsCubit`؛ الحالة تحمل `hasGeminiKey` فقط.

**أثر تغيير المفتاح والرابط**
- `service_locator.dart` يستخرج دالة `buildDialogueEngine(...)`: مفتاح موجود فيُنشأ `GeminiDialogueAdapter(apiKey: key)` وعند الفشل أو الغياب `LocalDialogueEngine()` (يحافظ على 3.15). قراءة الـ vault القديمة للمفتاح تُزال لأن لا أحد يكتبه.
- عند حفظ مفتاح جديد يستدعي `SettingsCubit` رد نداء `onGeminiKeyChanged` (يُحقن من الـ locator) يقوم بـ `unregister<DialogueEnginePort>()` ثم `registerSingleton` بمحرك جديد. المستهلك `DialoguePipeline` يحل المحرك كسولاً عند كل إرسال (`() => getIt<DialogueEnginePort>()`)، فيأخذ المفتاح الجديد فوراً. بديل مرفوض: مغلّف `SwitchableDialogueEngine` يفوّض الدوال الخمس، لأنه كود أكثر لنفس النتيجة.
- تنبيه: `DialogueCubit` يحتفظ بمرجع قديم للمحرك، لكنه غير مستخدم (تحذير analyze). أي مستهلك مستقبلي يجب أن يحل المحرك كسولاً.
- رابط SyCore: `SyCoreVaultAdapter` ينشئ `SyCore(server: Uri.parse(url))` داخل `initialize`، والـ cubits تحتفظ بمرجعه. إعادة التهيئة غير بسيطة، فيُحفظ الرابط وتعرض النافذة رسالة "يسري بعد إعادة تشغيل التطبيق". `activeSycoreUrl` يبقى ثابتاً خلال الجلسة كي لا تعرض تبويبة Privacy رابطاً لا يطابق الاتصال الفعلي.

**إبطال المفتاح (2.9)**: خطوة يدوية للمؤلف. لا تُكتب أي قيمة مفتاح في أي ملف.

#### W5: AppBar والإعدادات (D5)

**الحالة**: `SettingsCubit extends Cubit<AppSettings>` في `lib/src/app/settings/settings_cubit.dart`. `AppSettings` كائن غير قابل للتغيير يحمل `languageCode` (`ar`/`en`)، `themeMode`، `sycoreServerUrl`، `hasGeminiKey`، `restartRequired`. لا يُستخدم freezed هنا لتجنب `build_runner`؛ تُنفَّذ `==`/`hashCode` و`copyWith` يدوياً. يُقرأ من `SettingsRepository` عند الإنشاء (الافتراضيات: `ar` و`ThemeMode.system`، لحفظ 3.9 و3.10) ويُسجَّل في `service_locator` قبل اختيار محرك الحوار.

**`MyApp`**: يبقى `const`. يلتف `MaterialApp` بـ `BlocBuilder<SettingsCubit, AppSettings>` ويأخذ `locale: Locale(s.languageCode)` و`themeMode: s.themeMode`. باقي الحقول (`theme`، `darkTheme`، `supportedLocales`، `localizationsDelegates`) كما هي. في `main()` يُغلَّف `MyApp` بـ `BlocProvider.value(value: getIt<SettingsCubit>(), ...)` داخل `ScreenUtilInit`.

**`AppBootstrap`**: إضافة `appBar: AppBar(title: ..., actions: [...])` بثلاثة `IconButton` مع `tooltip`:
- اللغة: يعرض اللغة الهدف (AR/EN) ويستدعي `toggleLanguage()`.
- الوضع: الأيقونة حسب `Theme.of(context).brightness`، ويحفظ صراحةً `light` أو `dark`.
- الإعدادات: يفتح `showDialog` بالنافذة.

**نافذة الإعدادات** (`settings_dialog.dart`، عناصر material_ui فقط: `AlertDialog`، `Form`، `TextFormField`، `TextButton`، `FilledButton`):
- `GEMINI_API_KEY`: `obscureText: true` مع زر إظهار/إخفاء. لا يُملأ الحقل بالمفتاح المحفوظ؛ يُعرض "مفتاح محفوظ" عندما `hasGeminiKey`. الحقل الفارغ يعني "بدون تغيير"، وزر منفصل "حذف المفتاح".
- `SYCORE_SERVER_URL`: validator يقبل فقط `Uri.tryParse` ناجحاً مع `scheme` ∈ {`http`، `https`} و`host` غير فارغ. الحقل الفارغ يعيد الافتراضي.
- أزرار: حفظ (تعطيل أثناء الحفظ، يتحقق من `validate()`) وإلغاء (لا يغيّر شيئاً).
- نص ثابت يوضح أن المفتاح يُخزَّن محلياً على الجهاز بدون تشفير.

**قيود معروفة (تحتاج قرار المؤلف)**:
- نصوص الواجهة مكتوبة بالعربية داخل الكود ولا يوجد تحميل لـ `assets/localization/*.json` في `lib/` (grep). تبديل AR/EN سيغيّر اتجاه الواجهة ونصوص widgets الخاصة بـ Material فقط، أما نصوص التطبيق فتبقى عربية. تعريبها خارج نطاق هذا الإصلاح.
- تبويبة Privacy تحتوي `SliverAppBar` خاصاً بها، وإضافة AppBar عام ستنتج شريطين. يُتحقق بصرياً في التشغيل اليدوي وتُقرَّر المعالجة (needs verification).

#### W6: خط المعالجة في شاشة المساء (D6)

**القرار**: `DialogueCubit` الحالي لا يوفّر المطلوب (لا يحجب ولا يستدعي المحرك، وحالاته freezed مبنية حول الجلسات وإضافة حالات تتطلب `build_runner`). لذلك يُضاف صنف Dart نقي `DialoguePipeline` في `lib/src/features/dialogue/logic/dialogue_pipeline.dart` بدلاً من تعديل الـ cubit. البديل المقبول: دالة `DialogueCubit.sendMessage(String rawText)`، مرفوض الآن لما سبق.

**الواجهة**:
```
class DialoguePipeline {
  DialoguePipeline({required PrivacyGuardPort guard,
                    required DialogueEnginePort Function() engine});
  Future<PipelineResult> send(String rawText, List<DialogueMessage> redactedHistory);
}
// PipelineResult: PipelineReply(DialogueMessage reply, String redactedText)
//               | PipelineCrisis(String redactedText, String localNotice)
//               | PipelineFailure(PipelineFailureKind kind, String redactedText?)
```

**الخوارزمية** (تفشل مغلقة fail-closed):
```
1. map := await guard.redactSensitiveData(rawText)          // إن رمت: PipelineFailure(redaction) ولا يُستدعى المحرك
2. crisis := await guard.detectCrisisIndicators(rawText)    // محلي فقط؛ CrisisIndicator.detectedText يحمل النص الخام ولا يُسجَّل ولا يُرسل
   إن لم تكن null: PipelineCrisis(localNotice ثابت) ولا يُستدعى المحرك      // قرار تصميمي صغير قابل للحذف
3. reply := await engine().generateResponse(map.redacted, redactedHistory)   // الاستدعاء الوحيد للمحرك في المشروع
   إن رمى: PipelineFailure(engine)
4. return PipelineReply(reply, map.redacted)
```

- `redactedHistory` تحتوي رسائل محتواها `content` هو النص المحجوب فقط (للمستخدم والمساعد). الشاشة تحتفظ بالنص الخام فقط في عرض الفقاعات داخل ذاكرة الـ State.
- `CrisisIndicator` موجود في الكود، لكن شاشة بطاقة الدعم غير موجودة. لذلك يقتصر الإصلاح على رسالة محلية ثابتة وليس على واجهة دعم كاملة.
- لا تُدرج `DialogueMessage` في سلاسل أو سجلات: `toString()` الحالي يستدعي `content.substring(0, 50)` ويرمي `RangeError` للنصوص الأقصر.
- لا تُعرض رسالة الاستثناء للمستخدم (قد تتضمن تفاصيل من `GeminiDialogueAdapter`). تُعرض رسائل عربية ثابتة.

**الشاشة** (`evening_tab_screen.dart`): تحل `DialoguePipeline` من `getIt` (أو من وسيط اختياري في المُنشئ للاختبار)، وتحذف `Future.delayed` الوهمي. تتجاهل الإرسال إن كان `_isLoading` أو كان النص فارغاً بعد `trim()`. على `PipelineFailure` تضيف فقاعة مساعد برسالة ثابتة (مثل "تعذّر إنشاء رد الآن. حاول مرة أخرى بعد قليل.") وتُنهي حالة التحميل. على `PipelineCrisis` تعرض `localNotice`. حالة التحميل موجودة أصلاً (`CircularProgressIndicator`).

**حدّ معروف**: `SycoreGuardAdapter` مبسّط ويعتمد على regex، ونمط `person` لا يلتقط الأسماء العربية. الـ invariant يضمن الترتيب والمدخل، ولا يضمن جودة الحجب. يجب ألا يدّعي README حجباً كاملاً للبيانات الشخصية.

#### W7: المستودع والمسابقة (D7)

1. **LICENSE**: نص MIT القياسي، `Copyright (c) <YEAR> Nasreddine Loukriz`. السنة من `date +%Y` (الناتج الحالي 2026).
2. **README.md** (يستبدل المحتوى الافتراضي)، بالبنية في 2.14:
   - الوصف والمزايا (Privacy-first، SyCore blind server adapter مع الرجوع إلى vault محلي، Local-first، حوار AI عبر Gemini مع بديل محلي، اكتشاف العادات).
   - الإعداد: `flutter pub get`، ثم إدخال `GEMINI_API_KEY` و`SYCORE_SERVER_URL` من نافذة الإعدادات (انظر W4 البند 5)، وتشغيل `flutter run -d linux`. أمر `dart run build_runner build --delete-conflicting-outputs` يُذكر فقط إن شُغّل فعلاً ونجح (ملفات `.freezed.dart` موجودة وغير مُستثناة من git، فلا حاجة له للتشغيل العادي؛ needs verification).
   - Kiro: المواصفات تحت `.kiro/specs/` (`systep`، `comprehensive-fixes`، `flutter-350-compatibility`) من requirements وdesign وtasks. **لا يُذكر عدد المهام ولا نسبة الإنجاز**: `tasks.md` يعلّم مهمتين كمنجزتين دون وجود مخرجاتهما (LICENSE، واجهة الأزمة). إن أُريد عدد، يُحسب بأمر shell وقت الكتابة ويُوصف كعدد مهام لا كإنجاز.
   - البنية: Clean Architecture وBLoC وPorts & Adapters (يتطابق مع هيكل `lib/src/core/domain/ports` و`infrastructure/adapters` و`features/*/logic/cubit`).
   - حدود معروفة: الحجب مبني على أنماط regex مبسّطة؛ `LocalFallbackVaultAdapter` غير آمن تشفيرياً حسب تعليقاته؛ مفتاح Gemini يُخزَّن محلياً بدون تشفير.
   - الترخيص (MIT).
   - **Pre-existing code disclosure**: `sycore_guard` (`NasreddineLoukriz/sycore_guard`) و`sycore_client` (`NasreddineLoukriz/SyCore`، المسار `packages/sycore_client`) من حساب المؤلف على GitHub، والإلهام المعماري والتصميمي من مشروع المؤلف elfulk. تُذكر كما وردت في `pubspec.yaml` و`bugfix.md`.
   - لا يُدرج في README ادعاء غير متحقق منه (مثل نجاح اتصال SyCore، أو دعم منصات لم تُجرَّب). الحقيقة المتحقق منها: Flutter 3.50.1، وتشغيل Linux هو المستهدف.
3. **خطوات git** (لا تُغيَّر إعدادات git، ولا commit أو push بدون المؤلف):
   1. تعديل `.gitignore` (W4) أولاً.
   2. `git init -b main`.
   3. `git check-ignore -v .env` يجب أن يطبع القاعدة؛ و`git check-ignore -v .kiro` يجب ألا يطبع شيئاً (رمز خروج 1).
   4. `git add -n .` مراجعة القائمة: لا `.env` ولا `build/` ولا `.dart_tool/`، ووجود `.kiro/` و`lib/` و`LICENSE` و`.env.example`.
   5. بعد `git add` المحدد: `git grep --cached -nE "AIza[0-9A-Za-z_-]{20,}"` لا يعيد شيئاً، و`git ls-files | grep -E '^\.env$'` لا يعيد شيئاً.
   6. الـ commit الأول والرفع للمؤلف.
4. **ملاحظة نظافة**: جذر المشروع يحوي ملفات توثيق مولّدة سابقاً (`ADAPTERS_IMPLEMENTATION.md`، `REAL_PIPELINE.md`، `QUICK_START.txt` وغيرها). لم تُراجَع، وقد تتضمن ادعاءات غير مؤكدة. لا يربطها README. قرار تضمينها أو نقلها للمؤلف.

**قائمة المؤلف اليدوية (الموعد: الجمعة 4 ديسمبر، 2:00 PM PT، بدون تمديد)**
- [ ] إبطال مفتاح Gemini الحالي وإنشاء مفتاح جديد، وإدخاله من نافذة الإعدادات فقط.
- [ ] إنشاء مستودع GitHub عام ورفع المشروع.
- [ ] إظهار ترخيص MIT في قسم About للمستودع.
- [ ] التأكد من أهلية تاريخ بدء المشروع (30 أكتوبر أو بعده) والإفصاح عن الكود السابق.
- [ ] تسجيل فيديو أقل من 3 دقائق للتطبيق على الجهاز المقصود، ورفعه علنياً على YouTube مبكراً.
- [ ] تعبئة نموذج Devpost (الرابط أو خطوات الاختبار، الفئة، وصف استخدام Kiro).
- [ ] تأكيد قبول أعضاء الفريق للدعوات.
- [ ] إعادة قراءة Official Rules.
- [ ] عدم تعديل المستودع أو الفيديو بعد الموعد.

### بنود تحتاج تحقق (Needs verification)

1. أن استبدال الاستيراد في الملفات التسعة لا يحتاج `import 'package:flutter/foundation.dart'` إضافياً لأي ملف (تحقق بـ analyze).
2. أن `Theme.of(context)` المستورد من flutter في `dialogue_bubble.dart` و`privacy_indicator.dart` يقرأ ثيماً خاطئاً قبل الإصلاح (فرضية، تؤكدها المقارنة اللونية قبل/بعد).
3. أن حذف `flutter_localizations` من `pubspec.yaml` آمن مع `generate: true` (غير منفَّذ، ملاحظة فقط).
4. توقيع `AppErrorCard` وسلوك `DialogueBubble.isRedacted` (لم يُقرآ كاملين) إن أُريد استخدامهما لعرض الخطأ.
5. وجود شريطين عند إضافة `AppBar` مع `SliverAppBar` في تبويبة Privacy.
6. أن ابتلاع `initializeHive()` للأخطاء لا يترك `systep_settings` مغلقاً في بيئة المؤلف (يعالجه الرجوع للذاكرة في `HiveSettingsStore`، لكن الحفظ حينها لا يستمر).
7. أن `GeminiDialogueAdapter` لا يضع المفتاح في نص استثناءاته (لهذا لا تُعرض رسائل الاستثناء للمستخدم ولا تُسجَّل).
8. نجاح `dart run build_runner build` قبل أن يذكره README.
9. محتوى `.env` الحالي: هل يحمل سراً فعلياً؟ (grep لنمط `AIza` لم يجد شيئاً، لكنه لا يثبت الخلو.)
10. اعتماد المؤلف لقرار أن مصدر القيم الفعلي هو الإعدادات المحفوظة (طبقة dotenv فارغة بعد إزالة الـ asset).
11. اعتماد المؤلف لقرار رسالة الأزمة المحلية الثابتة وعدم استدعاء المحرك عند اكتشاف أزمة.

## Testing Strategy

### Validation Approach

نهج من مرحلتين: كشف counterexamples على الكود غير المصلَح، ثم التحقق من الإصلاح والحفاظ على السلوك. قبل أي تعديل تُؤخذ لقطة: `cp -r lib /tmp/systep_baseline_lib` (لا حاجة لـ git ولا لتغيير إعداداته).

### Exploratory Bug Condition Checking

**Goal**: إثبات العيوب على الكود الحالي قبل الإصلاح.

**Test Cases**:
1. **Analyze**: `flutter analyze --no-pub` يعطي خطأين في `main.dart:37-38` (ثبت بالفعل).
2. **Widget test compile**: `flutter test` يفشل في ترجمة `test/widget_test.dart` (ثبت بالفعل).
3. **Grep D1/D2**: `grep -rn "package:flutter/material.dart" lib` يعيد 9 ملفات، و`grep -n "^import '';" lib/src/core/infrastructure/config/service_locator.dart` يعيد سطراً.
4. **D4**: `.gitignore` لا يحتوي `.env`، و`pubspec.yaml` يحتوي `- .env`.
5. **D5**: اختبار widget: `find.byType(AppBar)` لا يجد شيئاً في `AppBootstrap` (يفشل قبل الإصلاح).
6. **D6**: اختبار pipeline يفشل لعدم وجود الصنف، و`grep -n "Future.delayed" evening_tab_screen.dart` يجد الرد المزيّف.
7. **D7**: `ls LICENSE` يفشل، و`git rev-parse` يفشل (ليس مستودعاً).

**Expected Counterexamples**:
- عدم تطابق نوعي `ThemeData` يمنع الترجمة والاختبارات معاً.
- Possible causes: ترحيل ناقص إلى material_ui، وتحميل `.env` كـ asset، وغياب طبقة إعدادات.

### Fix Checking

**Goal**: التحقق أن كل مدخل يحقق شرط العيب يعطي السلوك المتوقع.

**Pseudocode:**
```
FOR ALL X WHERE isBugCondition(X) DO
  result := fixedProject(X)
  ASSERT expectedBehavior(result)
END FOR

FUNCTION expectedBehavior(result)
  RETURN noFlutterMaterialImportUnderLib(result)
     AND analyzeErrors(result) = 0
     AND NOT containsEmptyImport(result.serviceLocator)
     AND noException(pump(MyApp)) AND exists(BottomNavigationBar)
     AND ignores('.env') AND NOT '.env' IN assets AND startsWithoutDotenvFile(result)
     AND hasAppBarWithToggles(AppBootstrap) AND settingsPersist(result)
     AND ( FOR ALL rawText: engineInputs(rawText) NOT CONTAINS secretsOf(rawText)
           AND redactCalledBeforeEngine )
     AND exists('LICENSE') AND readmeHasRequiredSections AND isGitRepo AND NOT ignores('.kiro')
END FUNCTION
```

**الفحوص**:
1. `flutter analyze --no-pub`: 0 errors (التحذيرات والـ info خارج المعيار).
2. `grep -rn "package:flutter/material.dart" lib` لا يعيد شيئاً. `grep -n "^import '';" lib/.../service_locator.dart` لا يعيد شيئاً.
3. `.env` مُتجاهَل ومفقود من الـ assets: `git check-ignore -v .env` و`grep -n "\.env" pubspec.yaml` (يبقى فقط ما يخص `.env.example` إن ذُكر، ولا يُدرج كـ asset).
4. اختبار widget لـ `MyApp` بإعداد localization حقيقي (انظر أدناه).
5. اختبار وحدة لـ `SettingsCubit`/`SettingsRepository` بـ `MemorySettingsStore`: الأولوية محفوظ > dotenv > افتراضي (باستخدام `dotenv.testLoad`)، تبديل اللغة والوضع يحفظ ويُسترجع، رابط غير صالح (`ftp://x`، فارغ المضيف) يُرفض، المفتاح لا يظهر في `AppSettings.toString()`.
6. تشغيل Linux يدوي: التبويبات الثلاثة (Steps، Evening، Privacy Shield)، تبديل اللغة والوضع، حفظ إعدادات، إرسال رسالة في Evening، ومراقبة المخرجات لغياب "No MaterialLocalizations found".
7. LICENSE وREADME: وجود الملفات، والأقسام المطلوبة بـ grep، وأن README لا يحتوي نمط مفتاح.

### Preservation Checking

**Goal**: التحقق أن المدخلات غير المعيبة تعطي النتيجة نفسها.

**Pseudocode:**
```
FOR ALL X WHERE NOT isBugCondition(X) DO
  ASSERT originalProject(X) = fixedProject(X)
END FOR
```

**Testing Approach**: اختبارات property-based (حلقة عشوائية بـ `Random` ببذرة ثابتة، بلا تبعية جديدة) بنهج observation-first على الكود غير المصلَح.

**Test Cases**:
1. **المحولات والـ ports والـ entities**: `diff -rq /tmp/systep_baseline_lib/src/core/infrastructure/adapters lib/src/core/infrastructure/adapters` وكذلك `domain/ports` و`domain/entities` تعطي لا اختلاف.
2. **بصمة الثيم**: اختبار يستورد `app_theme.dart` فقط (يُترجم قبل الإصلاح وبعده) يستخرج قيم `colorScheme.primary`، و`scaffoldBackgroundColor`، وأحجام خطوط `textTheme`، وألوان `AppColors.forBrightness` للنمطين، ويقارنها بثوابت تُسجَّل من الكود الحالي (تحت `ScreenUtilInit`).
3. **أسماء الصناديق**: ناتج `grep -n "openBox(" lib` مطابق للأساس.
4. **الافتراضيات**: `SettingsCubit` بمخزن فارغ يعطي `ar` و`ThemeMode.system`.
5. **الرجوع الاحتياطي**: `buildDialogueEngine` بدون مفتاح يعيد `LocalDialogueEngine`.
6. **ملفات material_ui الثمانية** لم تتغير (`diff` مع اللقطة)، عدا الملفات التي يمسها W5 وW6 عن قصد.

### Unit Tests

- `DialoguePipeline` مع fakes (`FakePrivacyGuard implements PrivacyGuardPort`، `RecordingEngine implements DialogueEnginePort` يسجّل كل استدعاء ويرمي `UnimplementedError` في الدوال غير المستخدمة):
  - **zero-leak**: لـ 200 نص عشوائي (بذرة ثابتة) مبنيّ من أجزاء تحوي أسراراً معروفة (اسم، هاتف، بريد، اسم عربي يحجبه الـ fake)، كل استدعاء مسجّل للمحرك لا يحوي أي سر في `userMessage` ولا في `content` أو `redactedContent` أو `metadata.toString()` لأي رسالة من السجل.
  - **الترتيب**: سجل الأحداث هو `[redact, engine]` بهذا الترتيب.
  - **fail-closed**: إن رمى الحاجب فعدد استدعاءات المحرك صفر والنتيجة `PipelineFailure`.
  - **الأزمة**: عند إرجاع `CrisisIndicator` فعدد استدعاءات المحرك صفر والنتيجة `PipelineCrisis`.
  - **فشل المحرك**: النتيجة `PipelineFailure(engine)` ولا يظهر النص الخام في أي حقل منها.
- فحص ثابت: `grep -rn "generateResponse" lib` يعيد موضعاً واحداً خارج المحولات هو `dialogue_pipeline.dart`، ولا إشارة لـ `DialogueEnginePort` في `evening_tab_screen.dart`.
- `SettingsRepository` و`SettingsCubit` كما في بند 5 أعلاه، مع التحقق أن حفظ مفتاح جديد يستدعي `onGeminiKeyChanged` مرة واحدة، وأن تغيير الرابط يضبط `restartRequired`.

### Property-Based Tests

- قاعدة zero-leak أعلاه كخاصية على نطاق نصوص عشوائية.
- خاصية: لأي مخزن إعدادات عشوائي المحتوى، `resolveSycoreUrl()` تعطي دائماً رابطاً صالحاً (http/https بمضيف).
- بصمة الثيم ثابتة قبل/بعد على نطاق `Brightness`.

### Integration Tests

- **widget_test**: يلزم تعديل `test/widget_test.dart`. الاختبار الحالي يبني `MyApp()` بدون `ScreenUtilInit` ولا service locator ولا `BlocProvider`، والثيم يستخدم `.h`/`.w`/`.sp` من ScreenUtil، وتبويبة Privacy تقرأ `getIt<EncryptedStoragePort>()`. الاختبار المعدّل:
  1. `setUp`: `GetIt.instance.reset()` ثم تسجيل fakes لـ `EncryptedStoragePort` وللـ `DialoguePipeline`، و`SettingsCubit` بمخزن ذاكرة.
  2. `pumpWidget(ScreenUtilInit(designSize: Size(375, 812), builder: (_, __) => BlocProvider.value(value: settingsCubit, child: const MyApp())))` ثم `pump()`.
  3. التأكيدات: `find.byType(BottomNavigationBar)` يجد عنصراً واحداً، و`tester.takeException()` يساوي null، و`find.byType(AppBar)` موجود، والتنقل بين التبويبات الثلاثة بلا استثناء، والنقر على زر اللغة يغيّر `Directionality` إلى LTR.
  4. إن رمى `ScreenUtil` استثناءً رغم `ScreenUtilInit` في بيئة الاختبار فيُعالَج بحسب الرسالة (needs verification؛ لم يُشغَّل هذا الاختبار بعد).
- **تشغيل Linux يدوي** للتبويبات الثلاثة (البند 6 في Fix Checking).
- **بحث أسرار** قبل التسليم: `git grep --cached` كما في W7.
