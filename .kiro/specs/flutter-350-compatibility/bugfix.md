# Bugfix Requirements Document

## Introduction

مشروع SyStep Flutter يحتاج إلى إصلاح شامل للتوافق مع Flutter 3.50 ومتطلبات مسابقة Kiroween 2026 (موعد التسليم: الجمعة 4 ديسمبر، الساعة 2:00 PM PT، بدون تمديد). المشاكل الرئيسية تشمل: خلط حزمتين مختلفتين لواجهات Material في الكود (`package:flutter/material.dart` و `package:material_ui/material_ui.dart`)، استيراد فارغ `import '';`، ضرورة التحقق من MaterialLocalizations عبر تشغيل التطبيق، تسريب محتمل لمفتاح Gemini الحقيقي عبر ملف `.env` غير المستثنى من git والمضمّن كـ asset، نقص وظائف واجهة أساسية (AppBar، الإعدادات، ربط شاشة المساء بالمحرك الحقيقي)، وملفات التوثيق الناقصة (LICENSE و README).

حقائق تم التحقق منها قبل كتابة هذه الوثيقة:
- `flutter analyze` يعيد حاليًا خطأين (error) في `lib/main.dart` السطرين 37 و 38: `The argument type 'ThemeData' can't be assigned to the parameter type 'ThemeData?'`. السبب أن `buildLightTheme()` و `buildDarkTheme()` في `app_theme.dart` تعيدان `ThemeData` من `package:flutter/material.dart`، بينما `MaterialApp` في `main.dart` قادم من `material_ui`، وهما نوعان مختلفان. نتيجة ذلك أن `flutter test` لا يترجم حاليًا أيضًا. (كانت النتيجة 0 أخطاء قبل أن يُنقَل `main.dart` إلى `material_ui`.)
- 9 ملفات تستخدم `package:flutter/material.dart` و 8 ملفات تستخدم `package:material_ui/material_ui.dart` (الإصدار `material_ui ^1.11.1`).
- `material_ui 1.11.1` يصدّر `GlobalMaterialLocalizations` (مع `delegates`)، و `lib/main.dart` يستورد `material_ui` فقط ويستخدم `localizationsDelegates: GlobalMaterialLocalizations.delegates`.
- السطر 18 من `lib/src/core/infrastructure/config/service_locator.dart` ما زال يحتوي `import '';`.
- ملف `.env` غير موجود في `.gitignore` ومعرّف كـ asset في `pubspec.yaml`.
- مجلد المشروع حاليًا ليس مستودع git، ولا يوجد ملف `LICENSE` في الجذر.

هذا الإصلاح ضروري لضمان:
- عمل التطبيق بشكل صحيح مع Flutter 3.50 على Linux
- عدم تسريب أي أسرار في المستودع أو داخل حزمة التطبيق
- توافق المشروع مع معايير المسابقة
- توثيق احترافي للمشروع

---

## Bug Analysis

### Current Behavior (Defect)

#### 1.1 خلط حزمتي Material في نفس الكود

**1.1** WHEN يخلط المشروع بين `package:flutter/material.dart` (في 9 ملفات) و `package:material_ui/material_ui.dart` (في 8 ملفات، الإصدار ^1.11.1) THEN توجد قاعدة كود غير موحّدة قد تسبب عدم توافق أنواع (types) أو سلوك غير متوقع في runtime، وقد ظهر هذا فعليًا كخطأ ترجمة في `lib/main.dart:37-38` (`ThemeData` من flutter لا يُقبل مكان `ThemeData` من material_ui)

**1.2** WHEN تحتوي الملفات التالية على `import 'package:flutter/material.dart'` THEN تبقى خارج التوحيد على material_ui، و `ThemeData` المبني في `app_theme.dart` (المستورد من flutter/material.dart) غير متوافق في النوع مع `MaterialApp` القادم من material_ui (تم التحقق عبر `flutter analyze`):
- `lib/src/core/widgets/dialogue_bubble.dart`
- `lib/src/core/widgets/privacy_indicator.dart`
- `lib/src/core/widgets/redaction_badge.dart`
- `lib/src/core/design_system/theme/app_theme.dart`
- `lib/src/core/design_system/theme/app_colors.dart`
- `lib/src/core/design_system/constants/app_radius.dart`
- `lib/src/core/widgets/app_error_card.dart`
- `lib/src/core/widgets/app_section_card.dart`
- `lib/src/core/widgets/app_badge.dart`

#### 1.2 استيراد فارغ

**1.3** WHEN يتم تحليل أو تنفيذ ملف `lib/src/core/infrastructure/config/service_locator.dart` THEN يوجد في السطر 18 استيراد غير صالح `import '';` يجب عدم بقائه في الكود

#### 1.3 MaterialLocalizations (بند تحقق)

**1.4** WHEN يُخلط `package:flutter/material.dart` مع `flutter_localizations` و widgets من material_ui THEN قد يظهر الخطأ "No MaterialLocalizations found" في `BottomNavigationBar` (داخل `lib/src/app/boot/app_bootstrap.dart`) أو في `TextField` (داخل `lib/src/core/widgets/input_field.dart`)، ولم يتم تأكيد غياب هذا الخطأ فعليًا بتشغيل التطبيق

#### 1.4 تسريب مفتاح Gemini (ثغرة أمنية)

**1.5** WHEN يحتوي ملف `.env` على قيمة حقيقية للمتغير `GEMINI_API_KEY` وهو غير مدرج في `.gitignore` THEN يمكن أن يُرفع المفتاح إلى المستودع العام عند أول `git add` / `git push`

**1.6** WHEN يكون `.env` معرّفًا كـ asset في `pubspec.yaml` THEN يُضمَّن الملف (بما فيه المفتاح) داخل حزمة التطبيق المبنية ويمكن استخراجه منها

**1.7** WHEN تم عرض قيمة المفتاح في نص محادثة (chat transcript) THEN يُعتبر المفتاح مكشوفًا ويجب إبطاله، ولا تُكتب قيمته في هذه الوثيقة أو في أي ملف spec

#### 1.5 وظائف الواجهة الناقصة

**1.8** WHEN يُفتح `AppBootstrap` (`lib/src/app/boot/app_bootstrap.dart`) THEN لا يوجد AppBar يوفّر تبديلًا سريعًا للغة (AR/EN) أو تبديل الوضع الفاتح/الداكن أو نافذة إعدادات لإدخال `GEMINI_API_KEY` و `SYCORE_SERVER_URL`

**1.9** WHEN يرسل المستخدم رسالة من `lib/src/features/dialogue/presentation/screens/evening_tab_screen.dart` THEN تعتمد الشاشة على `Future.delayed` ورد جاهز مزيّف (canned reply) بدل المرور عبر خط المعالجة الحقيقي، ولا توجد حالات تحميل (loading) أو خطأ (error) حقيقية

#### 1.6 غياب التحقق النهائي

**1.10** WHEN تنتهي التعديلات دون تحقق شامل THEN لا يوجد دليل على أن `flutter analyze` يعطي 0 أخطاء، وأن التطبيق يعمل على Linux، وأن التبويبات الثلاثة تعمل

#### 1.7 متطلبات المسابقة الناقصة

**1.11** WHEN لا يوجد ملف LICENSE في المشروع THEN المشروع لا يتوافق مع متطلبات المسابقة التي تتطلب ترخيص مفتوح المصدر ظاهرًا

**1.12** WHEN يحتوي README.md على محتوى generic افتراضي فقط THEN المشروع يفتقر للتوثيق الاحترافي المطلوب، بما في ذلك وصف المشروع، تعليمات الإعداد، شرح استخدام Kiro، البنية المعمارية، الترخيص، والإفصاح عن الكود السابق

**1.13** WHEN لا يكون المجلد مستودع git ولم تتم مراجعة `.gitignore` THEN لا يمكن تسليم المشروع كمستودع عام، وقد يُستثنى مجلد `.kiro` أو تُرفع أسرار عن غير قصد

---

### Expected Behavior (Correct)

#### 2.1 توحيد الاستيرادات مع خطوة تحقق

**2.1** WHEN تُوحَّد جميع ملفات المشروع على `package:material_ui/material_ui.dart` THEN التطبيق SHALL يعمل بدون أخطاء compilation أو runtime، ولا يبقى أي استيراد لـ `package:flutter/material.dart` في `lib/`

**2.2** WHEN يتم استبدال الاستيرادات في الملفات التسعة المذكورة في 1.2 THEN SHALL يتم أولًا التحقق مما إذا كان `ThemeData` المبني في `app_theme.dart` متوافقًا في النوع مع `MaterialApp` من material_ui، ثم يُنفَّذ الاستبدال، ويُشغَّل `flutter analyze` للتأكد من 0 أخطاء، وتعمل جميع widgets المعتمدة على Material Design بشكل صحيح

#### 2.2 حذف الاستيراد الفارغ

**2.3** WHEN يتم حذف السطر 18 (`import '';`) من `service_locator.dart` THEN التطبيق SHALL يبدأ بدون خطأ وتتم تهيئة Service Locator بنجاح

#### 2.3 التحقق من MaterialLocalizations

**2.4** WHEN يعتمد `lib/main.dart` على `material_ui` فقط مع `localizationsDelegates: GlobalMaterialLocalizations.delegates` وتُوحَّد بقية الملفات على material_ui THEN SHALL يتم تأكيد ذلك بتشغيل التطبيق فعليًا دون ظهور "No MaterialLocalizations found" من `BottomNavigationBar` أو من `TextField` في `input_field.dart`

**2.5** WHEN يكون `main.dart` صحيحًا THEN SHALL يعمل `BottomNavigationBar` في `app_bootstrap.dart` كما هو بدون أي بديل مخصص (custom replacement)

#### 2.4 معالجة تسريب المفتاح

**2.6** WHEN يتم تأمين ملف `.env` THEN SHALL يُضاف `.env` إلى `.gitignore`، ويُزال `.env` من قائمة assets في `pubspec.yaml`

**2.7** WHEN تُحمَّل إعدادات التطبيق THEN SHALL تُحمَّل بطريقة بديلة آمنة (إعدادات وقت التشغيل تُخزَّن عبر التطبيق نفسه)، ويكون تحميل dotenv اختياريًا وغير قاتل (غياب الملف لا يوقف التطبيق)

**2.8** WHEN يحتاج مطوّر جديد لإعداد المشروع THEN SHALL يوجد ملف `.env.example` يحتوي قيمًا بديلة (placeholders) فقط بدون أي سر حقيقي

**2.9** WHEN كان المفتاح الحالي مكشوفًا THEN SHALL يقوم المؤلف بإبطال (rotate) مفتاح Gemini وإنشاء مفتاح جديد، ولا تُكتب أي قيمة مفتاح داخل أي ملف spec أو README أو كود

#### 2.5 وظائف الواجهة

**2.10** WHEN يُعرض `AppBootstrap` THEN SHALL يحتوي على AppBar يوفّر: تبديلًا سريعًا للغة AR/EN، تبديل الوضع الفاتح/الداكن، ونافذة إعدادات (dialog) لإدخال `GEMINI_API_KEY` و `SYCORE_SERVER_URL` وحفظها

**2.11** WHEN يرسل المستخدم رسالة من `evening_tab_screen.dart` THEN SHALL يمر النص أولًا عبر `PrivacyGuardPort` (حجب محلي)، ثم عبر `DialogueEnginePort` (Gemini أو `LocalDialogueEngine` كبديل)، مع عرض حالة تحميل وحالة خطأ، ومع الحفاظ على zero-leak: النص الخام SHALL NOT يصل إلى محرك الحوار أو الشبكة بدون حجب

#### 2.6 التحقق النهائي

**2.12** WHEN تكتمل جميع الإصلاحات THEN SHALL يعطي `flutter analyze` عدد 0 أخطاء، ويُشغَّل التطبيق على Linux، وتعمل التبويبات الثلاثة (Steps، Evening، Privacy Shield)

#### 2.7 LICENSE و README

**2.13** WHEN يتم إنشاء ملف `LICENSE` بترخيص MIT (صاحب الحقوق: Nasreddine Loukriz) في جذر المشروع THEN المشروع SHALL يتوافق مع متطلبات الترخيص في المسابقة

**2.14** WHEN يتم تحديث `README.md` THEN SHALL يحتوي على:
- وصف المشروع (SyStep: Zero-leak privacy habit tracker powered by Gemini AI)
- المزايا (Features): Privacy-first architecture، Blind Server، Local-first، AI dialogue، Habit discovery
- تعليمات الإعداد: `flutter pub get`، نسخ `.env.example` إلى `.env`، تشغيل `build_runner`
- كيف استُخدم Kiro: specs (requirements/design/tasks) تحت `.kiro/specs`، workflow قائم على الـ spec (spec-driven)، ومهام الـ agent
- نظرة عامة على البنية المعمارية (Clean Architecture، BLoC، Ports & Adapters)
- الترخيص (MIT)
- قسم "Pre-existing code disclosure" يذكر: حزمتا `sycore_guard` و `sycore_client` من GitHub الخاص بالمؤلف (`NasreddineLoukriz/sycore_guard` و `NasreddineLoukriz/SyCore`)، وإلهام البنية ونظام التصميم من مشروع المؤلف elfulk
- عدم ادعاء أي معلومة لا يمكن التحقق منها

---

## Kiroween 2026 Submission Requirements

**الموعد النهائي:** الجمعة 4 ديسمبر، الساعة 2:00 PM PT. لا تمديد، ويُقفل المشروع عند الموعد. SHALL NOT يتم تعديل المستودع أو الفيديو أو المواد المرتبطة بعد الموعد.

### قابل للأتمتة داخل المستودع

**4.1** WHEN يُجهَّز المستودع للتسليم THEN SHALL يوجد ملف `LICENSE` في الجذر

**4.2** WHEN يُجهَّز المستودع للتسليم THEN SHALL يحتوي `README.md` على تعليمات الإعداد (setup)

**4.3** WHEN يُجهَّز المستودع للتسليم THEN SHALL يوجد مجلد `.kiro` في جذر المستودع و SHALL NOT يكون مدرجًا في `.gitignore`

**4.4** WHEN يُجهَّز المستودع للتسليم THEN SHALL يكون الكود المصدري والـ assets مضمَّنين في المستودع

**4.5** WHEN يُجهَّز المستودع للتسليم THEN SHALL NOT تُرفع أي أسرار (لا `.env` حقيقي ولا مفاتيح في الكود أو الوثائق)

**4.6** WHEN يُجهَّز المستودع للتسليم THEN SHALL يتم تنفيذ `git init` (المجلد حاليًا ليس مستودع git)

**4.7** WHEN يُجهَّز المستودع للتسليم THEN SHALL تتم مراجعة `.gitignore` للتأكد من استثناء `.env` وعدم استثناء `.kiro` وعدم استثناء ملفات مطلوبة

### خطوات يدوية للمؤلف (لا يمكن أتمتتها)

- [ ] إنشاء مستودع GitHub عام ورفع المشروع إليه
- [ ] جعل ترخيص المصدر المفتوح ظاهرًا في قسم About للمستودع
- [ ] التأكد أن المشروع بدأ في أو بعد 30 أكتوبر (المشاريع الجديدة فقط مؤهلة) والإفصاح عن الكود السابق
- [ ] تسجيل فيديو عرض (demo) مدته أقل من 3 دقائق يُظهر التطبيق يعمل على الجهاز المقصود
- [ ] رفع الفيديو على YouTube بشكل عام (public) دون موسيقى أو علامات تجارية بدون حقوق، والرفع مبكرًا لأن الرفع قد يستغرق ساعات
- [ ] تعبئة نموذج Devpost: رابط التطبيق العامل أو بيانات الدخول/خطوات الاختبار إن كان خاصًا، اختيار الفئة والجوائز الإضافية، وصف كيفية استخدام Kiro
- [ ] التأكد من أن كل أعضاء الفريق قبلوا دعواتهم
- [ ] إعادة قراءة القواعد الرسمية (Official Rules)

---

### Unchanged Behavior (Regression Prevention)

#### 3.1 وظائف التطبيق الأساسية

**3.1** WHEN تعمل ميزات التطبيق الأساسية (Dialogue، Habits، Privacy) بشكل صحيح قبل الإصلاح THEN النظام SHALL CONTINUE TO الحفاظ على نفس الوظائف بعد تغيير الاستيرادات

**3.2** WHEN يستخدم التطبيق Clean Architecture مع BLoC state management THEN النظام SHALL CONTINUE TO الحفاظ على نفس البنية المعمارية والفصل بين الطبقات

#### 3.2 التكامل مع الخدمات الخارجية

**3.3** WHEN يتصل التطبيق بـ SyCore blind server و Gemini AI THEN النظام SHALL CONTINUE TO العمل مع نفس المحولات (adapters) والاتصالات بدون تغيير في السلوك

**3.4** WHEN يستخدم التطبيق GetIt للـ dependency injection THEN النظام SHALL CONTINUE TO تهيئة الخدمات بنفس الطريقة (باستثناء إزالة السطر الفارغ)

#### 3.3 التخزين والبيانات

**3.5** WHEN يخزن التطبيق البيانات في Hive boxes THEN النظام SHALL CONTINUE TO القراءة والكتابة من نفس boxes بنفس البنية

**3.6** WHEN يستخدم التطبيق encrypted storage للبيانات الحساسة THEN النظام SHALL CONTINUE TO تشفير وفك تشفير البيانات بنفس الطريقة

#### 3.4 الموضوعات والتصميم

**3.7** WHEN يطبق التطبيق Light و Dark themes THEN النظام SHALL CONTINUE TO عرض نفس الموضوعات والألوان والأنماط بعد تغيير الاستيرادات

**3.8** WHEN يستخدم التطبيق AppColors و AppRadius من design system THEN النظام SHALL CONTINUE TO تطبيق نفس القيم التصميمية

#### 3.5 اللغات والـ Localization

**3.9** WHEN يدعم التطبيق اللغتين العربية والإنجليزية THEN النظام SHALL CONTINUE TO دعم كلتا اللغتين بنفس الطريقة بعد التحقق من MaterialLocalizations

**3.10** WHEN يستخدم التطبيق RTL layout للعربية THEN النظام SHALL CONTINUE TO عرض الواجهة بنفس الاتجاه

#### 3.6 الملفات غير المتأثرة

**3.11** WHEN تحتوي ملفات أخرى في المشروع على `package:material_ui/material_ui.dart` بالفعل THEN النظام SHALL CONTINUE TO العمل مع هذه الملفات بدون أي تعديل غير لازم

**3.12** WHEN يحتوي `main.dart` على استيرادات material_ui الصحيحة و `GlobalMaterialLocalizations.delegates` THEN النظام SHALL CONTINUE TO استخدام نفس الاستيرادات ونفس `localizationsDelegates` بدون تغيير

#### 3.7 الخصوصية والبدائل الاحتياطية

**3.13** WHEN يعالج التطبيق نصوص المستخدم THEN النظام SHALL CONTINUE TO ضمان zero-leak privacy: لا يصل النص الخام إلى الشبكة أو محرك الحوار بدون حجب

**3.14** WHEN يكون خادم SyCore غير متاح THEN النظام SHALL CONTINUE TO الرجوع إلى `LocalFallbackVaultAdapter`

**3.15** WHEN يكون Gemini غير متاح أو لا يوجد مفتاح THEN النظام SHALL CONTINUE TO الرجوع إلى `LocalDialogueEngine`
