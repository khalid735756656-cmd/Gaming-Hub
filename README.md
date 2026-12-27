# Gaming Hub
تطبيق Flutter جامعي لاكتشاف الألعاب وتقييمها وإدارة المفضلة وسجل المشاهدة.

## المكتبات المستخدمة
- Flutter وDart: بناء الواجهات والمنطق.
- firebase_core: تهيئة Firebase.
- firebase_auth: تسجيل الحسابات واستمرار جلسة المستخدم.
- cloud_firestore: قاعدة بيانات سحابية NoSQL للتقييمات والمفضلة وسجل المشاهدة.
- http: طلب بيانات RAWG API.
- cached_network_image: تحميل صور الألعاب وتخزينها مؤقتاً مع صورة بديلة عند الفشل.
- shared_preferences: تخزين نتائج API مؤقتاً لاستخدامها عند ضعف الاتصال.
- carousel_slider: شريط الألعاب المميزة.
- card_swiper: شرائح الألعاب المشابهة والأعلى تقييماً.
- percent_indicator: مؤشرات تقدم وعدد تقييمات المستخدم.

## قاعدة البيانات
يستخدم التطبيق Cloud Firestore، وهي قاعدة بيانات سحابية من نوع NoSQL. اخترناها لتزامن بيانات المستخدم عبر الأجهزة، وتكاملها المباشر مع Firebase Authentication، وتحديثها الفوري دون إدارة خادم SQL.
- users/{uid}: ملف المستخدم.
- users/{uid}/favorites/{gameId}: المفضلة.
- users/{uid}/history/{gameId}: سجل المشاهدة.
- ratings/{gameId_uid}: تقييم واحد لكل مستخدم ولكل لعبة.

## مصادر البيانات
RAWG API يوفر أسماء الألعاب وصورها وتاريخ الإصدار والتصنيفات والمنصات والتقييم العام والألعاب المقترحة. يتم طلب النتائج من API عند الحاجة، ولا يدّعي التطبيق تحميل كامل قاعدة RAWG.

## إعداد Firebase
1. فعّل Email/Password في Authentication.
2. أنشئ Cloud Firestore.
3. انشر ملف firestore.rules من تبويب Rules.
4. احتفظ بملف google-services.json في جذر المشروع.

## تشغيل Visual Studio Code
ثبت Flutter SDK وAndroid Studio وAndroid SDK وJava 17، ثم افتح مجلد المشروع في VS Code وثبت إضافة Flutter.
```bash
flutter doctor
flutter create --project-name gaming_hub --platforms=android .
flutter pub get
python scripts/setup_android.py
flutter run --dart-define=RAWG_API_KEY=YOUR_RAWG_KEY
```
على Windows استخدم py scripts/setup_android.py إذا لم يعمل python.

## بناء APK
```bash
flutter build apk --release --dart-define=RAWG_API_KEY=YOUR_RAWG_KEY
```
الناتج: build/app/outputs/flutter-apk/app-release.apk

## خصائص التطبيق
تسجيل حساب بشروط كلمة مرور (8 أحرف على الأقل، حرف كبير وصغير ورقم، ومنع الرموز)، استمرار تسجيل الدخول، بحث وفلترة حسب النوع والمنصة والسنة وتقييم RAWG، تفاصيل لعبة بالعربية، تقييم نجوم مع متوسط المستخدمين ومقارنته بتقييم RAWG، تعديل/حذف التقييم، المفضلة، الألعاب المشابهة، سجل المشاهدة، إنجازات، تخزين مؤقت، ومعالجة أخطاء الشبكة.

## ملاحظة وصف اللعبة
النبذة العربية ملخص مبني على تصنيفات RAWG، وليست ترجمة آلية حرفية للوصف الإنجليزي الكامل. قد تختلف الحقول المتاحة من لعبة إلى أخرى.
