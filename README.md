# Gaming Hub

تطبيق Flutter جامعي بسيط لعرض الألعاب والبحث عنها وتقييمها.

## التقنيات
- Flutter وDart
- RAWG API لبيانات الألعاب والصور والبحث
- Firebase Authentication للحسابات
- Cloud Firestore للتقييمات

## تجهيز Firebase
1. افتح Firebase Console.
2. فعّل Authentication ثم Email/Password.
3. أنشئ Cloud Firestore.
4. احتفظ بملف google-services.json ولا ترفعه إلى مستودع عام.
5. بعد إنشاء ملفات Android انسخ الملف إلى android/app/.
6. شغّل سكربت الإعداد: bash scripts/setup_android.sh
7. انشر قواعد قاعدة البيانات الموجودة في firestore.rules.

## مفتاح RAWG
المفتاح الذي أرسلته سابقاً ظهر في المحادثة، لذلك أنشئ مفتاحاً جديداً ولا تستخدم القديم.
شغّل التطبيق بهذا الأمر:

```bash
flutter run --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

مفتاح API داخل تطبيق الهاتف يمكن استخراجه؛ هذا مناسب للعرض الجامعي فقط. عند نشر التطبيق استخدم خادماً وسيطاً لحمايته.

## التشغيل
```bash
flutter create --project-name gaming_hub --platforms=android .
flutter pub get
# انسخ google-services.json إلى android/app/
bash scripts/setup_android.sh
flutter run --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

## بناء APK
```bash
flutter build apk --release --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

مكان APK:
`build/app/outputs/flutter-apk/app-release.apk`

## قاعدة البيانات
- users/{uid}: اسم المستخدم والبريد وتاريخ إنشاء الحساب.
- ratings/{gameId_uid}: تقييم واحد لكل مستخدم ولكل لعبة، ويحتوي gameId وgameName وimage وuserId وstars وupdatedAt.

## البناء عبر GitHub Actions
أضف GitHub Repository Secrets التالية:
- FIREBASE_ANDROID_JSON: محتوى ملف google-services.json كاملاً.
- RAWG_API_KEY: مفتاح RAWG الجديد.

بعدها شغّل workflow باسم Build Flutter APK.
