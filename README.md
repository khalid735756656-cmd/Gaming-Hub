# Gaming Hub

تطبيق Flutter لاستعراض الألعاب وإنشاء حسابات محلية وتقييم الألعاب لكل مستخدم.

## المتطلبات
- Flutter stable
- Android SDK
- Java 17

## التشغيل محلياً
```bash
flutter create --project-name gaming_hub --platforms=android .
flutter pub get
flutter test
flutter run
```

## بناء APK
```bash
flutter build apk --debug
```

ملف APK الناتج: `build/app/outputs/flutter-apk/app-debug.apk`

## البناء التلقائي
شغّل workflow باسم **Build Flutter APK** من تبويب Actions في GitHub. يعمل تلقائياً عند الدفع إلى فرع `main`.
ينشئ ملفات Android عند غيابها، يشغّل الاختبارات، ثم يرفع APK كـ Artifact.

## تخزين البيانات
تُحفظ الحسابات والتقييمات في قاعدة SQLite محلية على الجهاز. لا يوجد خادم مصادقة أو مزامنة بين الأجهزة في النسخة الحالية.
