import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../services/database_helper.dart';
import '../services/invoice_service.dart';
import '../services/settings_service.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  List<Map<String, dynamic>> _sales = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sales = await DatabaseHelper.instance.getAllSales();
    setState(() {
      _sales = sales;
      _loading = false;
    });
  }

  Future<void> _reprint(Map<String, dynamic> sale, {required bool thermal}) async {
    final saleId = sale['id'] as int;
    final date = DateTime.parse(sale['date'] as String);
    final total = (sale['total'] as num).toDouble();
    final rows = await DatabaseHelper.instance.getSaleItems(saleId);

    final items = rows
        .map((r) => InvoiceLine(
              name: r['name'] as String,
              price: (r['price'] as num).toDouble(),
              quantity: (r['quantity'] as num).toInt(),
            ))
        .toList();

    final storeName = await SettingsService.getStoreName();
    final storePhone = await SettingsService.getStorePhone();
    final storeAddress = await SettingsService.getStoreAddress();

    if (thermal) {
      final bytes = await InvoiceService.buildThermalReceipt(
        saleId: saleId,
        date: date,
        items: items,
        total: total,
        storeName: storeName,
        storePhone: storePhone,
        storeAddress: storeAddress,
      );
      await Printing.layoutPdf(
        onLayout: (format) async => bytes,
        format: const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm),
      );
    } else {
      final bytes = await InvoiceService.buildInvoice(
        saleId: saleId,
        date: date,
        items: items,
        total: total,
        storeName: storeName,
        storePhone: storePhone,
        storeAddress: storeAddress,
      );
      await Printing.layoutPdf(onLayout: (format) async => bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل المبيعات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _sales.isEmpty
              ? const Center(child: Text('لا توجد عمليات بيع بعد'))
              : ListView.builder(
                  itemCount: _sales.length,
                  itemBuilder: (context, index) {
                    final sale = _sales[index];
                    final date = DateTime.parse(sale['date'] as String);
                    final formattedDate = DateFormat('yyyy/MM/dd - HH:mm').format(date);
                    return ExpansionTile(
                      leading: const Icon(Icons.receipt),
                      title: Text('${(sale['total'] as num).toStringAsFixed(2)} د.ج'),
                      subtitle: Text(formattedDate),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.print),
                            tooltip: 'طباعة الفاتورة',
                            onSelected: (value) => _reprint(sale, thermal: value == 'thermal'),
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'a4', child: Text('فاتورة A4')),
                              PopupMenuItem(value: 'thermal', child: Text('وصل حراري')),
                            ],
                          ),
                          const Icon(Icons.expand_more),
                        ],
                      ),
                      children: [
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: DatabaseHelper.instance.getSaleItems(sale['id'] as int),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(),
                              );
                            }
                            final items = snapshot.data!;
                            return Column(
                              children: items
                                  .map((item) => ListTile(
                                        dense: true,
                                        title: Text(item['name'] as String),
                                        trailing: Text(
                                          '${item['quantity']} × ${(item['price'] as num).toStringAsFixed(2)} د.ج',
                                        ),
                                      ))
                                  .toList(),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}
