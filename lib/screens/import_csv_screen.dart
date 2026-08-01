import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/csv_import_service.dart';
import '../services/excel_import_service.dart';
import '../services/database_helper.dart';

class ImportCsvScreen extends StatefulWidget {
  const ImportCsvScreen({super.key});

  @override
  State<ImportCsvScreen> createState() => _ImportCsvScreenState();
}

class _ImportCsvScreenState extends State<ImportCsvScreen> {
  List<Product> _preview = [];
  List<String> _errors = [];
  String? _fileName;
  bool _loading = false;
  bool _imported = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls', 'csv'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() {
      _loading = true;
      _imported = false;
      _fileName = result.files.single.name;
    });

    final file = File(result.files.single.path!);
    final extension = result.files.single.extension?.toLowerCase() ?? '';

    List<Product> products;
    List<String> errors;

    if (extension == 'xlsx' || extension == 'xls') {
      final importResult = await ExcelImportService.importFromFile(file);
      products = importResult.products;
      errors = importResult.errors;
    } else {
      final importResult = await CsvImportService.importFromFile(file);
      products = importResult.products;
      errors = importResult.errors;
    }

    setState(() {
      _preview = products;
      _errors = errors;
      _loading = false;
    });
  }

  Future<void> _confirmImport() async {
    if (_preview.isEmpty) return;
    setState(() => _loading = true);
    await DatabaseHelper.instance.insertProductsBatch(_preview);
    setState(() {
      _loading = false;
      _imported = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استيراد المنتجات من Excel / CSV')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.blue.shade50,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'يدعم ملفات Excel (xlsx) و CSV، ويتعرّف تلقائيًا على الأعمدة\n'
                  'بغض النظر عن ترتيبها، مثل:\n'
                  'اسم السلعة، الباركود، سعر البيع، الكمية بالمخزون...\n\n'
                  'إن لم يجد صف عنوان معروف، يعتمد الترتيب الافتراضي:\n'
                  'barcode | name | price | quantity | category',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _pickFile,
              icon: const Icon(Icons.folder_open),
              label: Text(_fileName ?? 'اختر ملف Excel أو CSV'),
            ),
            const SizedBox(height: 12),
            if (_loading) const LinearProgressIndicator(),
            if (!_loading && _preview.isNotEmpty) ...[
              Text(
                'تم العثور على ${_preview.length} منتج صالح للاستيراد'
                '${_errors.isNotEmpty ? " (${_errors.length} سطر به مشاكل)" : ""}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    ..._preview.take(50).map((p) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.check_circle, color: Colors.green, size: 18),
                          title: Text(p.name),
                          subtitle: Text('${p.barcode} • ${p.quantity} وحدة'),
                          trailing: Text('${p.price.toStringAsFixed(2)} د.ج'),
                        )),
                    if (_preview.length > 50)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text('... و ${_preview.length - 50} منتج آخر'),
                      ),
                    if (_errors.isNotEmpty) ...[
                      const Divider(),
                      const Text('أخطاء تم تجاهلها:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      ..._errors.take(20).map((e) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text('• $e', style: const TextStyle(color: Colors.red, fontSize: 12)),
                          )),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_imported)
                const Card(
                  color: Colors.green,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'تم استيراد المنتجات بنجاح إلى قاعدة البيانات ✅',
                      style: TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: _confirmImport,
                  icon: const Icon(Icons.save),
                  label: Text('تأكيد الاستيراد (${_preview.length} منتج)'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
