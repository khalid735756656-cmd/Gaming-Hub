# Gaming Hub

تطبيق Flutter جامعي بسيط لعرض الألعاب والبحث عنها وتقييمها.

## التقنيات
- Flutter وDart
- RAWG API لبيانات الألعاب والصور والبحث
- Firebase Authentication للحسابات
- Cloud Firestore للتقييمات

## إعداد Firebase
1. افتح Firebase Console.
2. فعّل Authentication ثم Email/Password.
3. أنشئ Cloud Firestore.
4. انسخ ملف google-services.json إلى android/app/.
5. أضف Google Services Gradle Plugin كما هو موضح في إعداد Android الرسمي.
6. انشر قواعد firestore.rules من هذا المستودع.

## مفتاح RAWG
المفتاح الذي أرسلته سابقاً ظهر في المحادثة، لذلك لا تستخدمه مرة ثانية. أنشئ مفتاحاً جديداً.
شغّل التطبيق بهذا الأمر:

```bash
flutter run --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

مفتاح API داخل تطبيق الهاتف يمكن استخراجه؛ هذا مقبول للعرض الجامعي فقط. عند نشر التطبيق استخدم خادماً وسيطاً لحمايته.

## التشغيل
```bash
flutter create --project-name gaming_hub --platforms=android .
flutter pub get
flutter run --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

## بناء APK
```bash
flutter build apk --release --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

## قاعدة البيانات
- users/{uid}: اسم المستخدم والبريد وتاريخ إنشاء الحساب.
- ratings/{gameId_uid}: تقييم واحد لكل مستخدم ولكل لعبة، ويحتوي gameId وgameName وimage وuserId وstars وupdatedAt.
