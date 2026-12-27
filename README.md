# Gaming Hub

تطبيق Flutter جامعي بسيط لعرض الألعاب والبحث عنها وتقييمها.

## التقنيات
- Flutter وDart
- RAWG API لبيانات الألعاب والصور والبحث
- Firebase Authentication للحسابات
- Cloud Firestore للتقييمات

## إعداد Firebase
1. افتح Firebase Console للمشروع الموجود في ملف google-services.json.
2. فعّل Authentication ثم Email/Password.
3. أنشئ Cloud Firestore.
4. انشر قواعد قاعدة البيانات الموجودة في firestore.rules.

ملف google-services.json موجود في المشروع ومخصص لتطبيق Android ذي الحزمة com.example.gaming_hub.

## مفتاح RAWG
المفتاح الذي أرسلته سابقاً ظهر في المحادثة، لذلك أنشئ مفتاحاً جديداً ولا تستخدم القديم.
شغّل التطبيق بهذا الأمر:

```bash
flutter run --dart-define=RAWG_API_KEY=YOUR_NEW_RAWG_KEY
```

مفتاح API داخل تطبيق الهاتف يمكن استخراجه؛ هذا مناسب للعرض الجامعي فقط. عند نشر التطبيق استخدم خادماً وسيطاً لحمايته.

## التشغيل على اللابتوب
```bash
flutter create --project-name gaming_hub --platforms=android .
flutter pub get
python scripts/setup_android.py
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
أضف Secret باسم RAWG_API_KEY في إعدادات المستودع، ثم شغّل workflow باسم Build Flutter APK. إذا لم تضفه، سيُبنى التطبيق لكن لن تظهر الألعاب من RAWG إلى أن تضيف مفتاحك الجديد.
