import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../services/database_helper.dart';
import '../services/excel_import_service.dart';
import 'home_screen.dart';

/// شاشة بدء التشغيل: عند أول تشغيل للتطبيق فقط، تُحمَّل قائمة
/// المنتجات المضمّنة (assets/sample_products.xlsx) تلقائيًا إلى قاعدة البيانات.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _message = 'جارٍ التحضير...';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final existingCount = await DatabaseHelper.instance.getProductsCount();

      if (existingCount == 0) {
        setState(() => _message = 'جارٍ تحميل قائمة المنتجات الأولية...');

        final data = await rootBundle.load('assets/sample_products.xlsx');
        final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

        final result = ExcelImportService.importFromBytes(bytes);

        if (result.products.isNotEmpty) {
          setState(() => _message = 'جارٍ حفظ ${result.products.length} منتج...');
          await DatabaseHelper.instance.insertProductsBatch(result.products);
        }
      }
    } catch (e) {
      // في حال تعذّر التحميل التلقائي، يواصل التطبيق العمل بشكل طبيعي
      // ويمكن للمستخدم استيراد المنتجات يدويًا من شاشة "استيراد من Excel/CSV"
      debugPrint('فشل التحميل التلقائي لقائمة المنتجات: $e');
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront, size: 72, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'تسيير سوبرماركات',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(_message, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
