import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../providers/cart_provider.dart';
import '../services/database_helper.dart';
import '../services/invoice_service.dart';
import '../services/settings_service.dart';
import 'scan_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _checkout(BuildContext context, {required bool thermal}) async {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد البيع'),
        content: Text('المجموع: ${cart.total.toStringAsFixed(2)} د.ج\nهل تريد إتمام عملية البيع؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('تأكيد')),
        ],
      ),
    );

    if (confirm != true) return;

    final items = cart.items
        .map((i) => InvoiceLine(name: i.product.name, price: i.product.price, quantity: i.quantity))
        .toList();
    final total = cart.total;

    final saleId = await DatabaseHelper.instance.recordSale(cart.items);
    cart.clear();

    if (!context.mounted) return;

    if (thermal) {
      // طباعة الوصل الحراري مباشرة دون سؤال إضافي
      await _printThermal(context, saleId: saleId, date: DateTime.now(), items: items, total: total);
      if (context.mounted) Navigator.pop(context);
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تمت عملية البيع بنجاح ✅'),
        content: const Text('هل تريد طباعة الفاتورة الآن؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, 'later'), child: const Text('لاحقًا')),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context, 'thermal'),
            icon: const Icon(Icons.receipt),
            label: const Text('وصل حراري'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, 'a4'),
            icon: const Icon(Icons.print),
            label: const Text('فاتورة A4'),
          ),
        ],
      ),
    );

    if (choice == 'a4') {
      await _printA4(context, saleId: saleId, date: DateTime.now(), items: items, total: total);
    } else if (choice == 'thermal') {
      await _printThermal(context, saleId: saleId, date: DateTime.now(), items: items, total: total);
    }

    if (context.mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _printA4(
    BuildContext context, {
    required int saleId,
    required DateTime date,
    required List<InvoiceLine> items,
    required double total,
  }) async {
    final storeName = await SettingsService.getStoreName();
    final storePhone = await SettingsService.getStorePhone();
    final storeAddress = await SettingsService.getStoreAddress();
    final bytes = await InvoiceService.buildInvoice(
      saleId: saleId,
      date: date,
      items: items,
      total: total,
      storeName: storeName,
      storePhone: storePhone,
      storeAddress: storeAddress,
    );
    if (context.mounted) {
      await Printing.layoutPdf(onLayout: (format) async => bytes);
    }
  }

  Future<void> _printThermal(
    BuildContext context, {
    required int saleId,
    required DateTime date,
    required List<InvoiceLine> items,
    required double total,
  }) async {
    final storeName = await SettingsService.getStoreName();
    final storePhone = await SettingsService.getStorePhone();
    final storeAddress = await SettingsService.getStoreAddress();
    final bytes = await InvoiceService.buildThermalReceipt(
      saleId: saleId,
      date: date,
      items: items,
      total: total,
      storeName: storeName,
      storePhone: storePhone,
      storeAddress: storeAddress,
    );
    if (context.mounted) {
      await Printing.layoutPdf(
        onLayout: (format) async => bytes,
        format: const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('السلة'),
        actions: [
          if (cart.items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'إفراغ السلة',
              onPressed: () => cart.clear(),
            ),
        ],
      ),
      body: cart.items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('السلة فارغة'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ScanScreen()),
                    ),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('امسح منتجًا'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: cart.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = cart.items[index];
                return Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.product.name,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.product.price.toStringAsFixed(2)} د.ج × ${item.quantity}',
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'الإجمالي: ${item.total.toStringAsFixed(2)} د.ج',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove, size: 18),
                                onPressed: () => cart.updateQuantity(item.product.barcode, item.quantity - 1),
                              ),
                              Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.add, size: 18),
                                onPressed: () {
                                  final error = cart.addProduct(item.product);
                                  if (error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          tooltip: 'حذف من السلة',
                          onPressed: () => cart.removeProduct(item.product.barcode),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text('عدد القطع: ${cart.itemCount}', style: const TextStyle(color: Colors.grey)),
                        const Spacer(),
                        Text(
                          'المجموع: ${cart.total.toStringAsFixed(2)} د.ج',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _checkout(context, thermal: true),
                            icon: const Icon(Icons.receipt),
                            label: const Text('وصل حراري'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _checkout(context, thermal: false),
                            icon: const Icon(Icons.point_of_sale),
                            label: const Text('تأكيد البيع'),
                            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
