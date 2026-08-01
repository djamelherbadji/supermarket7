import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/database_helper.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product; // إذا كانت null فهذا يعني إضافة منتج جديد
  final String? initialBarcode;

  const ProductFormScreen({super.key, this.product, this.initialBarcode});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _purchasePriceCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _quantityCtrl;
  late final TextEditingController _categoryCtrl;

  bool get _isEditing => widget.product != null;

  double? get _profitPreview {
    final purchase = double.tryParse(_purchasePriceCtrl.text.trim().replaceAll(',', '.'));
    final sale = double.tryParse(_priceCtrl.text.trim().replaceAll(',', '.'));
    if (purchase == null || sale == null) return null;
    return sale - purchase;
  }

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? widget.initialBarcode ?? '');
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _purchasePriceCtrl = TextEditingController(text: p != null ? p.purchasePrice.toString() : '');
    _priceCtrl = TextEditingController(text: p != null ? p.price.toString() : '');
    _quantityCtrl = TextEditingController(text: p != null ? p.quantity.toString() : '0');
    _categoryCtrl = TextEditingController(text: p?.category ?? '');
  }

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _nameCtrl.dispose();
    _purchasePriceCtrl.dispose();
    _priceCtrl.dispose();
    _quantityCtrl.dispose();
    _categoryCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final product = Product(
      barcode: _barcodeCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      purchasePrice: double.parse(
        (_purchasePriceCtrl.text.trim().isEmpty ? '0' : _purchasePriceCtrl.text.trim()).replaceAll(',', '.'),
      ),
      price: double.parse(_priceCtrl.text.trim().replaceAll(',', '.')),
      quantity: int.parse(_quantityCtrl.text.trim()),
      category: _categoryCtrl.text.trim(),
    );

    await DatabaseHelper.instance.insertOrUpdateProduct(product);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (widget.product == null) return;
    await DatabaseHelper.instance.deleteProduct(widget.product!.barcode);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل منتج' : 'إضافة منتج جديد'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _barcodeCtrl,
              enabled: !_isEditing, // لا يمكن تعديل الكود بار بعد الإنشاء (مفتاح أساسي)
              decoration: const InputDecoration(
                labelText: 'الكود بار (Barcode)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.qr_code),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'الكود بار مطلوب' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم المنتج',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'اسم المنتج مطلوب' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _purchasePriceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'سعر الشراء / التكلفة (د.ج)',
                helperText: 'يُستخدم لحساب هامش الربح في الإحصائيات',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.shopping_bag_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null; // اختياري، يُعتبر 0
                final val = double.tryParse(v.trim().replaceAll(',', '.'));
                if (val == null || val < 0) return 'سعر شراء غير صالح';
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'سعر البيع (د.ج)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'السعر مطلوب';
                final val = double.tryParse(v.trim().replaceAll(',', '.'));
                if (val == null || val < 0) return 'سعر غير صالح';
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            if (_profitPreview != null) ...[
              const SizedBox(height: 6),
              Text(
                'هامش الربح لكل وحدة: ${_profitPreview!.toStringAsFixed(2)} د.ج',
                style: TextStyle(
                  fontSize: 12,
                  color: _profitPreview! >= 0 ? Colors.green.shade700 : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantityCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الكمية المتوفرة',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.inventory),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'الكمية مطلوبة';
                final val = int.tryParse(v.trim());
                if (val == null || val < 0) return 'كمية غير صالحة';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryCtrl,
              decoration: const InputDecoration(
                labelText: 'الفئة (اختياري)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }
}
