# دليل مكونات واجهة المستخدم - SyStep

## نظرة عامة

هذا الدليل يصف جميع مكونات واجهة المستخدم المتاحة والشاشات الرئيسية في تطبيق SyStep.

---

## المكونات الأساسية (Core Components)

### 1. DialogueBubble

**المسار**: `lib/features/common/widgets/dialogue_bubble.dart`

**الوصف**: مكون لعرض رسائل الحوار بشكل مرئي جميل مع رسم بياني سلس.

**الاستخدام**:
```dart
DialogueBubble(
  role: 'user', // 'user' أو 'assistant'
  message: 'قبّلت ابني الصغير قبل النوم',
  isRedacted: true, // إذا كانت البيانات محجوبة
  onTap: () => print('تم النقر على الفقاعة'),
)
```

**الخصائص**:
- `role`: String - دور المتحدث ('user' أو 'assistant')
- `message`: String - نص الرسالة
- `isRedacted`: bool - هل البيانات محجوبة (يعرض شارة الحماية)
- `onTap`: VoidCallback - دالة عند النقر

**الميزات**:
- رسم بياني سلس (Fade + Slide)
- أيقونات توضيحية
- دعم RTL/LTR
- شارة حماية البيانات

---

### 2. InputField

**المسار**: `lib/features/common/widgets/input_field.dart`

**الوصف**: حقل إدخال متقدم مع عداد أحرف وأزرار إجراء.

**الاستخدام**:
```dart
InputField(
  controller: _textController,
  onSend: () => _handleSendMessage(),
  onVoicePressed: () => _handleVoiceInput(),
  hintText: 'شارك أفعالك...',
  maxCharacters: 500,
)
```

**الخصائص**:
- `controller`: TextEditingController - للتحكم في النص
- `onSend`: VoidCallback - عند الضغط على إرسال
- `onVoicePressed`: VoidCallback? - عند الضغط على الصوت
- `hintText`: String? - تلميح النص
- `maxCharacters`: int - الحد الأقصى للأحرف

**الميزات**:
- عداد أحرف حي
- زر إرسال (يتم تعطيله عند عدم وجود نص)
- زر صوت اختياري
- دعم RTL/LTR
- تنبيهات ألوان عند الاقتراب من الحد الأقصى

---

### 3. HabitCard

**المسار**: `lib/features/common/widgets/habit_card.dart`

**الوصف**: بطاقة عرض عادة واحدة مع إحصائيات وأزرار إجراء.

**الاستخدام**:
```dart
HabitCard(
  habitName: 'شرب الماء',
  occurrenceCount: 7,
  firstDetected: DateTime.now().subtract(Duration(days: 15)),
  lastOccurrence: DateTime.now().subtract(Duration(days: 1)),
  impact: 'تحسين الصحة والنشاط',
  onDelete: () => _deleteHabit(),
  onTap: () => _showHabitDetails(),
)
```

**الخصائص**:
- `habitName`: String - اسم العادة
- `occurrenceCount`: int - عدد مرات التكرار
- `firstDetected`: DateTime? - أول اكتشاف
- `lastOccurrence`: DateTime? - آخر تكرار
- `impact`: String? - التأثير النفسي
- `onDelete`: VoidCallback? - عند حذف العادة
- `onTap`: VoidCallback? - عند النقر على البطاقة

**الميزات**:
- أيقونات تعبيرية (تُختار حسب التأثير)
- شارة عدد التكرارات
- تواريخ بصيغة ودودة
- زر حذف مع تأكيد
- دعم RTL/LTR

---

### 4. PrivacyJourneyColumn

**المسار**: `lib/features/common/widgets/privacy_journey_column.dart`

**الوصف**: عرض رحلة البيانات في 3 مراحل (أصلي → محجوب → مشفر).

**الاستخدام**:
```dart
PrivacyJourneyColumn(
  originalText: 'أختي مريم عندها سكري، اسمي أحمد',
  redactedText: 'أختي [PERSON_1] عندها [HEALTH_1]، اسمي [PERSON_2]',
  encryptedText: 'YWthdXIzdWpkZkp6ZXN0aW5nQWVzMjU2R2NtV2l0aENvcnk=',
)
```

**الخصائص**:
- `originalText`: String - النص الأصلي
- `redactedText`: String - النص المحجوب
- `encryptedText`: String - النص المشفر

**الميزات**:
- 3 أعمدة ملونة (بني، أزرق، أخضر)
- شرح توضيحي شامل
- أسهم توضح التحويل
- زر نسخ للنص المشفر
- معلومات حماية البيانات

---

## الشاشات الرئيسية (Main Screens)

### 1. HomeScreen

**المسار**: `lib/features/common/screens/home_screen.dart`

**الوصف**: الشاشة الرئيسية مع تبويبات سفلية وقائمة إعدادات.

**الاستخدام**:
```dart
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const HomeScreen();
  }
}
```

**الميزات**:
- 3 تبويبات (المساء، الخطوات، الخصوصية)
- قائمة إعدادات (لغة، مظهر، حول)
- دعم التبديل الفوري للغة والمظهر
- شريط تطبيق مخصص

---

### 2. EveningTabScreen

**المسار**: `lib/features/dialogue/presentation/screens/evening_tab_screen.dart`

**الوصف**: شاشة الحوار الليلي - للتحدث عن الأفعال اليومية.

**الميزات**:
- عرض سجل الحوار مع رسم بياني سلس
- 5 أمثلة سريعة قابلة للنقر
- InputField مدمج
- محاكاة حوار مع تأخير واقعي
- حالة فارغة ودية

**الحالة المتتالية**:
```
الحالة الفارغة
    ↓
أمثلة سريعة (نقر) → ملء الحقل + إرسال
    ↓
رسالة المستخدم
    ↓
محاكاة استجابة المساعد (1.5 ثانية)
    ↓
عرض الرسالة مع رسم بياني
```

---

### 3. StepsTabScreen

**المسار**: `lib/features/habits/presentation/screens/steps_tab_screen.dart`

**الوصف**: شاشة العادات المكتشفة - عرض جميع العادات مع إحصائيات.

**الميزات**:
- قائمة HabitCard لكل عادة
- فلاتر: نشطة، الكل
- ترتيب: الحداثة، التكرار
- تحديث يدوي (pull to refresh)
- حذف عادات مع تأكيد
- حالة فارغة ودية

**الفلاتر المتاحة**:
- **الحداثة**: أحدث تكرار أولاً
- **التكرار**: الأكثر تكراراً أولاً
- **نشطة**: آخر تكرار خلال 14 يوم
- **الكل**: جميع العادات

---

### 4. PrivacyShieldTabScreen

**المسار**: `lib/features/privacy/presentation/screens/privacy_shield_tab_screen.dart`

**الوصف**: شاشة درع الخصوصية - عرض رحلة البيانات والحماية.

**الميزات**:
- محدد حوار (3 أمثلة)
- عرض PrivacyJourneyColumn الكامل
- معلومات حماية شاملة
- أزرار إجراء (حفظ لقطة، معلومات، سياسة)
- شرح توضيحي مفصل

**الأمثلة المتاحة**:
1. أسماء وصحة: "أختي مريم عندها سكري..."
2. جهات اتصال: "قابلت محمد وذهبنا إلى الكافيه..."
3. معرفات: "معرفتي الوطنية... بريدي..."

---

## نظام الألوان (Theme)

### المسار
`lib/core/utils/theme.dart`

### الألوان المتاحة
```dart
AppColors.lightBg          // أبيض
AppColors.lightBgAlt       // بيج فاتح
AppColors.lightText        // أسود داكن
AppColors.lightPrimary     // أزرق طبيعي
AppColors.lightAccent      // أخضر فاتح
AppColors.lightDivider     // رمادي فاتح

AppColors.darkBg           // أزرق داكن جداً
AppColors.darkBgAlt        // أزرق داكن
AppColors.darkText         // أبيض كسري
AppColors.darkPrimary      // أزرق فاتح
AppColors.darkAccent       // أخضر داكن
AppColors.darkDivider      // رمادي غامق

// الألوان الخاصة
AppColors.redactionColor   // أزرق فاتح (للحجب)
AppColors.encryptionColor  // أخضر (للتشفير)
AppColors.originalColor    // بني فاتح (للأصلي)
AppColors.errorColor       // أحمر (للأخطاء)
```

### المواضع
```dart
AppTheme.lightTheme()  // وضع فاتح كامل
AppTheme.darkTheme()   // وضع داكن كامل
```

---

## دعم RTL/LTR

جميع المكونات تدعم RTL/LTR بشكل كامل:

```dart
final textDirection = Directionality.of(context);
final isRTL = textDirection == TextDirection.rtl;

// استخدام في الـ padding
EdgeInsets.only(
  left: isRTL ? 0 : 8,
  right: isRTL ? 8 : 0,
)

// استخدام في الـ alignment
alignment: isRTL ? Alignment.centerRight : Alignment.centerLeft,

// استخدام في الـ textDirection
textDirection: textDirection,
```

---

## أمثلة الاستخدام

### مثال 1: عرض حوار
```dart
SingleChildScrollView(
  child: Column(
    children: [
      DialogueBubble(
        role: 'user',
        message: 'قبّلت ابني قبل النوم',
        isRedacted: true,
      ),
      DialogueBubble(
        role: 'assistant',
        message: 'هذا فعل جميل جداً! ❤️',
        isRedacted: false,
      ),
    ],
  ),
)
```

### مثال 2: عرض عادة
```dart
StepsTabScreen(
  habits: [
    HabitCard(
      habitName: 'شرب الماء',
      occurrenceCount: 7,
      firstDetected: DateTime(2024, 1, 10),
      lastOccurrence: DateTime(2024, 1, 25),
      impact: 'تحسين الصحة',
    ),
  ],
)
```

### مثال 3: رحلة البيانات
```dart
PrivacyJourneyColumn(
  originalText: 'أحمد من الرياض',
  redactedText: '[PERSON_1] من [LOCATION_1]',
  encryptedText: 'eW91cHJpdmFjeWlzc2FmZQ==',
)
```

---

## الملفات المتعلقة

### المكونات
- `lib/features/common/widgets/dialogue_bubble.dart`
- `lib/features/common/widgets/input_field.dart`
- `lib/features/common/widgets/habit_card.dart`
- `lib/features/common/widgets/privacy_journey_column.dart`

### الشاشات
- `lib/features/dialogue/presentation/screens/evening_tab_screen.dart`
- `lib/features/habits/presentation/screens/steps_tab_screen.dart`
- `lib/features/privacy/presentation/screens/privacy_shield_tab_screen.dart`
- `lib/features/common/screens/home_screen.dart`

### الأدوات
- `lib/core/utils/theme.dart`
- `lib/main.dart`

---

## الخطوات التالية

1. **ربط البيانات الحقيقية**: ربط المكونات بـ State Management (Provider)
2. **قاعدة البيانات**: ربط Hive للتخزين المحلي
3. **API Integration**: ربط API الحوار الحقيقي (Gemini)
4. **Recording**: تطبيق التسجيل الصوتي
5. **Testing**: كتابة اختبارات للمكونات والشاشات

---

**التاريخ**: 2024
**الإصدار**: 1.0.0
**المؤلف**: فريق SyStep
**الحالة**: ✅ مكتمل (UI/UX)
