import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/product.dart';
import '../services/database_helper.dart';

class StockUpdateScreen extends StatefulWidget {
  const StockUpdateScreen({super.key});

  @override
  State<StockUpdateScreen> createState() => _StockUpdateScreenState();
}

class _StockUpdateScreenState extends State<StockUpdateScreen> {
  final _searchCtrl = TextEditingController();
  List<Product> _searchResults = [];
  bool _searching = false;
  bool _scanning = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    final results = await DatabaseHelper.instance.getAllProducts(query: query.trim());
    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _searching = false;
    });
  }

  Future<void> _scanBarcode() async {
    setState(() => _scanning = true);
    final controller = MobileScannerController();
    String? scannedCode;

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 350,
          child: Stack(
            children: [
              MobileScanner(
                controller: controller,
                onDetect: (capture) {
                  final barcodes = capture.barcodes;
                  if (barcodes.isNotEmpty && scannedCode == null) {
                    scannedCode = barcodes.first.rawValue;
                    Navigator.pop(context);
                  }
                },
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const CircleAvatar(child: Icon(Icons.close)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await controller.dispose();
    setState(() => _scanning = false);

    if (scannedCode == null || !mounted) return;

    final product = await DatabaseHelper.instance.getProductByBarcode(scannedCode!);
    if (!mounted) return;

    if (product == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('لم يتم العثور على منتج بالباركود: $scannedCode')),
      );
      return;
    }

    _openAddStockDialog(product);
  }

  Future<void> _openAddStockDialog(Product product) async {
    final controller = TextEditingController();

    final addedQty = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الكمية الحالية في المخزون: ${product.quantity}', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الكمية المراد إضافتها',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.add_box_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final qty = int.tryParse(controller.text.trim());
              if (qty == null || qty <= 0) return;
              Navigator.pop(context, qty);
            },
            child: const Text('إضافة للمخزون'),
          ),
        ],
      ),
    );

    if (addedQty == null) return;

    final updated = await DatabaseHelper.instance.addStock(product.barcode, addedQty);
    if (!mounted) return;

    if (updated != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم تحديث المخزون: ${updated.name} → الكمية الآن ${updated.quantity} ✅')),
      );
      _search(_searchCtrl.text); // تحديث نتائج البحث المعروضة
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحديث المخزون')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _scanning ? null : _scanBarcode,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(_scanning ? 'جارٍ المسح...' : 'مسح الباركود لتحديث الكمية'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(child: Divider()),
                Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('أو')),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchCtrl,
              onChanged: _search,
              decoration: InputDecoration(
                labelText: 'ابحث عن منتج بالاسم أو الباركود',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _search('');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _searching
                  ? const Center(child: CircularProgressIndicator())
                  : _searchResults.isEmpty
                      ? Center(
                          child: Text(
                            _searchCtrl.text.isEmpty ? 'ابحث عن منتج لتحديث كميته' : 'لا توجد نتائج',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final p = _searchResults[index];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: p.quantity <= 5 ? Colors.red.shade100 : Colors.green.shade100,
                                  child: Text('${p.quantity}', style: const TextStyle(fontSize: 12)),
                                ),
                                title: Text(p.name),
                                subtitle: Text('الباركود: ${p.barcode}'),
                                trailing: FilledButton.tonalIcon(
                                  onPressed: () => _openAddStockDialog(p),
                                  icon: const Icon(Icons.add),
                                  label: const Text('إضافة'),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
