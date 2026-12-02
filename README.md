# MedReminder – تطبيق تذكير الأدوية الذكي

تطبيق Android متكامل مبني بـ **Flutter (Dart)** و **Kotlin** وفق معمارية **MVC** مع **GetX** و **SQLite**، يعمل بالكامل دون إنترنت، ومصمم بنظام تنبيهات دقيق لا يتوقف عن التذكير إلا بعد تأكيد المستخدم لتناول الجرعة.

---

## الميزات الرئيسية

- **تنظيم شامل للأدوية**: إضافة وتعديل وحذف والبحث عن الأدوية مع دعم الصور، الشكل الدوائي، الجرعة، تعليمات الاستخدام، وتواريخ البداية والنهاية.
- **جدولة مرنة**: مرة يومياً، مرتان، 3 مرات، 4 مرات، عدد مخصص، كل N ساعات، أيام محددة من الأسبوع، أو جدول مخصص.
- **نظام تنبيهات أصلي (Android Native + Kotlin)**:
  - يعتمد على `AlarmManager.setExactAndAllowWhileIdle` و `BroadcastReceiver` و `ForegroundService`.
  - يصدر صوت منبه واضح واهتزاز مع إشعار تفاعلي وشاشة تنبيه كاملة (`Full-Screen Intent`).
  - يتكرر تلقائياً **كل 5 دقائق** (أو حسب المدة المختارة) دون حد زمني حتى يضغط المستخدم على **أخذت الدواء**.
  - أزرار الإشعار (**أخذت الدواء** و **ذكّرني بعد 5 دقائق**) تعمل مباشرة عبر `AlarmActionReceiver` وتحدث قاعدة بيانات SQLite حتى عندما يكون التطبيق مغلقاً بالكامل.
  - إعادة جدولة تلقائية للتنبيهات والجرعات النشطة عند إعادة تشغيل الجهاز (`BOOT_COMPLETED`) أو تغيير الوقت/المنطقة الزمنية (`BootReceiver`).
- **متابعة المخزون**: خصم تلقائي عند تأكيد الجرعة فقط، وتنبيه عند انخفاض المخزون.
- **المواعيد والسجل والإحصائيات**: عرض يومي وأسبوعي وشهري، سجل جرعات محفوظ حتى بعد حذف الدواء، ورسوم بيانية لنسب الالتزام.
- **ثنائي اللغة والوضع الليلي**: دعم كامل للعربية (RTL) والإنجليزية (LTR)، والوضع الفاتح والداكن والتلقائي.
- **النسخ الاحتياطي**: تصدير واستيراد كامل لقاعدة البيانات بصيغة JSON.

---

## الهيكلية المعمارية (MVC)

```text
lib/
  app/
    bindings/         # GetX Dependency Injection
    constants/        # Colors & Constants
    routes/           # Named Routes
    theme/            # Light & Dark Material 3 Themes
    translations/     # Arabic & English Strings
  data/
    databases/        # SQLite Schema & Migrations (med_reminder.db)
    models/           # Medicine, Schedule, DoseLog, ActiveReminder
    repositories/     # Repository Pattern (CRUD & Transactions)
  controllers/        # GetX Controllers (Home, Medicine, Schedule, History, Settings, Notification)
  services/           # AlarmService, AudioService, SchedulerService, MedicineService, PermissionService
  views/              # Splash, Onboarding, Home, Medicines, Form, Schedule, History, Statistics, Settings, Alarm
  widgets/            # Reusable Cards, Badges, Empty States, Bottom Navigation
  utils/              # DateTime & Formatting Helpers

android/app/src/main/kotlin/com/example/dawa/
  MainActivity.kt            # MethodChannel & EventChannel Bridge
  AlarmScheduler.kt          # Exact AlarmManager Scheduling
  AlarmReceiver.kt           # Triggers ForegroundService & Schedules 5-min Repeat
  AlarmActionReceiver.kt     # Handles Notification Taken / Snooze Actions Offline
  AlarmForegroundService.kt  # Plays Alarm Audio (USAGE_ALARM) & Vibration
  BootReceiver.kt            # Restores Alarms on BOOT_COMPLETED & Time Changes
  NativeDoseDbHelper.kt      # Direct SQLite Access to med_reminder.db
  AlarmPreferences.kt        # Shared Alarm Preferences
```

---

## الصلاحيات وإعدادها على Android

1. **الإشعارات (`POST_NOTIFICATIONS`)**: لعرض تنبيهات الجرعات وأزرار التأكيد والتأجيل (Android 13+).
2. **التنبيهات الدقيقة (`SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`)**: لضمان انطلاق المنبه في الدقيقة المحددة تماماً حتى في وضع السكون (Doze Mode).
3. **شاشة التنبيه الكاملة (`USE_FULL_SCREEN_INTENT`)**: لإظهار شاشة التنبيه فوق شاشة القفل (Android 14+ قد يتطلب تفعيلها من إعدادات التطبيق).
4. **تجاهل تحسين البطارية (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`)**: يُنصح بتفعيله في بعض أجهزة الشركات المصنعة (Xiaomi, Huawei, Samsung) لمنع النظام من إيقاف الخدمة الخلفية.
5. **ملاحظة مهمة**: في حال قام المستخدم بعمل **إيقاف قسري (Force Stop)** للتطبيق من إعدادات Android، يمنع النظام تشغيل `BroadcastReceiver` حتى يتم فتح التطبيق مجدداً.

يمكن فحص وتفعيل جميع الصلاحيات من داخل التطبيق عبر: **الإعدادات ← حالة الصلاحيات**.

---

## البناء والتشغيل

```bash
# 1. جلب الحزم
flutter pub get

# 2. تشغيل التحليل والاختبارات
flutter analyze
flutter test

# 3. بناء ملف APK النهائي
flutter build apk --release
```

سيتم إنشاء ملف APK في:
`build/app/outputs/flutter-apk/app-release.apk`
