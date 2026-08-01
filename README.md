# تطبيق تسيير سوبرماركات (Flutter)

تطبيق كامل بلغة Flutter/Dart لتسيير سوبرماركات:
- 📷 مسح الباركود بكاميرا الهاتف (حزمة `mobile_scanner` - تدعم **Android Embedding v2** بالكامل، لا مشاكل v1).
- 📄 استيراد قائمة المنتجات من ملف **CSV**.
- 🗄️ قاعدة بيانات محلية (SQLite عبر `sqflite`) لتخزين المنتجات والمبيعات.
- 🛒 سلة مشتريات وعملية بيع (Checkout) تخصم الكميات تلقائيًا من المخزون.
- 📊 سجل كامل للمبيعات.

## ⚠️ ملاحظة مهمة
تمت كتابة كل أكواد المشروع يدويًا وبعناية، لكن بيئة العمل الحالية لا تحتوي على Flutter SDK ولا اتصال بـ pub.dev،
لذلك **لم أتمكن من تشغيل `flutter pub get` أو `flutter build` فعليًا للتأكد من الترجمة (compile)**.
الكود مبني وفق قواعد Flutter/Dart الصحيحة وإصدارات الحزم الحديثة، لكن يُنصح بتشغيل الأوامر أدناه فور فتح المشروع
على جهازك للتأكد من عدم وجود أي تعارض في إصدارات الحزم.

## المتطلبات
- تثبيت [Flutter SDK](https://docs.flutter.dev/get-started/install) (الإصدار 3.22 فما فوق يُفضّل).
- Android Studio أو VS Code مع إضافة Flutter.
- جهاز أندرويد حقيقي أو محاكي (الكاميرا لا تعمل جيدًا على بعض المحاكيات، يُفضّل جهاز حقيقي لاختبار المسح).

## خطوات التشغيل

```bash
# 1. فك ضغط المشروع ثم افتح الطرفية (terminal) داخل مجلده
cd supermarket_app

# 2. تحميل الحزم
flutter pub get

# 3. (اختياري لكن مستحسن) إعادة توليد ملفات المنصّة تلقائيًا
#    هذا يضمن توافق كامل مع جهازك دون التأثير على الكود الذي كتبناه في lib/
flutter create .

# 4. تشغيل التطبيق على جهاز متصل
flutter run
```

بعد تشغيل `flutter create .` تأكد أن ملف `android/app/src/main/AndroidManifest.xml`
لا يزال يحتوي على إذن الكاميرا و `flutterEmbedding = 2` كما هو موجود في النسخة المرفقة
(الأمر لا يحذف تعديلاتنا عادة، لكن راجع الملف للتأكد).

## بنية المشروع

```
lib/
  main.dart                     # نقطة الدخول
  models/
    product.dart                # نموذج المنتج
    cart_item.dart               # عنصر داخل السلة
  services/
    database_helper.dart         # كل عمليات قاعدة بيانات SQLite (منتجات + مبيعات)
    csv_import_service.dart      # تحليل ملفات CSV
  providers/
    cart_provider.dart           # إدارة حالة السلة (Provider/ChangeNotifier)
  screens/
    home_screen.dart             # الشاشة الرئيسية / لوحة التحكم
    scan_screen.dart             # مسح الباركود بالكاميرا
    product_list_screen.dart     # قائمة المنتجات (بحث، تعديل، حذف)
    product_form_screen.dart     # نموذج إضافة/تعديل منتج
    import_csv_screen.dart       # استيراد المنتجات من CSV
    cart_screen.dart             # السلة وإتمام البيع
    sales_history_screen.dart    # سجل المبيعات
assets/
  sample_products.csv           # ملف CSV نموذجي للتجربة
android/                        # إعدادات أندرويد (Embedding v2 مفعّل بشكل صريح)
```

## صيغة ملف CSV المطلوبة

```csv
barcode,name,price,quantity,category
6111234567890,حليب 1 لتر,120.00,50,ألبان
6111234567891,خبز أبيض,50.00,100,مخبوزات
```

- العمود الأول (`barcode`) **إجباري** ويُستخدم كمفتاح رئيسي: إذا كان الكود موجودًا مسبقًا في قاعدة
  البيانات سيتم **تحديث** بياناته بدل تكراره.
- الأعمدة `quantity` و `category` اختيارية.
- يدعم الفاصلة `,` والفاصلة المنقوطة `;` تلقائيًا.
- يوجد ملف تجريبي جاهز في `assets/sample_products.csv` يمكنك استيراده مباشرة للتجربة.

## لماذا لا توجد مشكلة v1 embedding؟
- تم استخدام `mobile_scanner` (وليس الحزم القديمة مثل `barcode_scan` أو `qr_code_scanner` غير المحدّثة) —
  وهي متوافقة بالكامل مع Android Embedding v2.
- `MainActivity.kt` يرث من `io.flutter.embedding.android.FlutterActivity` مباشرة (v2)، وليس أي كلاس v1 قديم.
- تم إضافة `<meta-data android:name="flutterEmbedding" android:value="2" />` صراحة في `AndroidManifest.xml`.
- جميع الحزم المستخدمة (`sqflite`, `file_picker`, `csv`, `provider`, `mobile_scanner`) محدّثة ومتوافقة مع Flutter الحديث و AndroidX بالكامل.

## تخصيص التطبيق
- **اسم الحزمة (applicationId)**: غيّره في `android/app/build.gradle` وفي مسار
  `android/app/src/main/kotlin/...` إذا أردت اسمًا مختلفًا عن `com.example.supermarket_app`.
- **العملة**: حاليًا "د.ج" (دينار جزائري) مكتوبة يدويًا في الشاشات، يمكنك استبدالها بحث/استبدال سريع.
- **الشعار وشاشة البدء**: عدّل `android/app/src/main/res/drawable/launch_background.xml` وأضف أيقونة في `mipmap`.

## أفكار للتطوير مستقبلاً
- مزامنة سحابية (Firebase/Supabase) بدل التخزين المحلي فقط.
- طباعة فاتورة عبر طابعة Bluetooth.
- دعم مستخدمين متعددين وصلاحيات (مدير/كاشير).
- تصدير سجل المبيعات إلى CSV/PDF.
