import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// سطر واحد في الفاتورة
class InvoiceLine {
  final String name;
  final double price;
  final int quantity;

  InvoiceLine({required this.name, required this.price, required this.quantity});

  double get total => price * quantity;
}

class InvoiceService {
  static pw.Font? _regular;
  static pw.Font? _bold;

  static Future<void> _ensureFonts() async {
    if (_regular != null && _bold != null) return;
    final regularData = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
    _regular = pw.Font.ttf(regularData);
    _bold = pw.Font.ttf(boldData);
  }

  /// يبني فاتورة PDF جاهزة للطباعة أو المشاركة، ويرجع محتوى الملف كـ bytes
  static Future<Uint8List> buildInvoice({
    required int saleId,
    required DateTime date,
    required List<InvoiceLine> items,
    required double total,
    String storeName = 'سوبر ماركت',
    String storePhone = '',
    String storeAddress = '',
  }) async {
    await _ensureFonts();

    final doc = pw.Document();
    final dateStr = DateFormat('yyyy/MM/dd - HH:mm').format(date);

    pw.Widget cell(String text, {bool bold = false, PdfColor? color}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: pw.Text(
          text,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            font: bold ? _bold : _regular,
            fontSize: 11,
            color: color ?? PdfColors.black,
          ),
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: _regular!, bold: _bold!),
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  storeName,
                  style: pw.TextStyle(font: _bold, fontSize: 24),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text('فاتورة بيع', style: pw.TextStyle(font: _regular, fontSize: 13, color: PdfColors.grey700)),
              ),
              if (storePhone.isNotEmpty || storeAddress.isNotEmpty) ...[
                pw.SizedBox(height: 2),
                pw.Center(
                  child: pw.Text(
                    [storeAddress, storePhone].where((s) => s.isNotEmpty).join('  -  '),
                    style: pw.TextStyle(font: _regular, fontSize: 10, color: PdfColors.grey600),
                  ),
                ),
              ],
              pw.SizedBox(height: 12),
              pw.Divider(color: PdfColors.grey400),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('رقم الفاتورة: #$saleId', style: pw.TextStyle(font: _bold, fontSize: 12)),
                  pw.Text('التاريخ: $dateStr', style: pw.TextStyle(font: _regular, fontSize: 12)),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Table(
                border: pw.TableBorder.all(width: 0.6, color: PdfColors.grey400),
                columnWidths: const {
                  0: pw.FlexColumnWidth(3.2),
                  1: pw.FlexColumnWidth(1),
                  2: pw.FlexColumnWidth(1.4),
                  3: pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      cell('المنتج', bold: true),
                      cell('الكمية', bold: true),
                      cell('السعر', bold: true),
                      cell('المجموع', bold: true),
                    ],
                  ),
                  ...items.map(
                    (item) => pw.TableRow(children: [
                      cell(item.name),
                      cell('${item.quantity}'),
                      cell(item.price.toStringAsFixed(2)),
                      cell(item.total.toStringAsFixed(2)),
                    ]),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                alignment: pw.Alignment.centerLeft,
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'المجموع الكلي: ${total.toStringAsFixed(2)} د.ج',
                  style: pw.TextStyle(font: _bold, fontSize: 16),
                ),
              ),
              pw.SizedBox(height: 30),
              pw.Divider(color: PdfColors.grey300),
              pw.Center(
                child: pw.Text(
                  'شكرًا لتعاملكم معنا',
                  style: pw.TextStyle(font: _regular, fontSize: 12, color: PdfColors.grey700),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  /// يبني وصل حراري (Thermal Receipt) بعرض 80مم مناسب لطابعات نقاط البيع الحرارية
  static Future<Uint8List> buildThermalReceipt({
    required int saleId,
    required DateTime date,
    required List<InvoiceLine> items,
    required double total,
    String storeName = 'سوبر ماركت',
    String storePhone = '',
    String storeAddress = '',
  }) async {
    await _ensureFonts();

    final doc = pw.Document();
    final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(date);

    // عرض 80مم، وارتفاع مفتوح (رول مستمر) يتمدد تلقائيًا حسب عدد الأصناف
    const pageFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 4 * PdfPageFormat.mm,
    );

    pw.Widget line({double height = 0.6}) => pw.Container(
          height: height,
          color: PdfColors.black,
          margin: const pw.EdgeInsets.symmetric(vertical: 4),
        );

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: _regular!, bold: _bold!),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(storeName, style: pw.TextStyle(font: _bold, fontSize: 15)),
              ),
              if (storeAddress.isNotEmpty)
                pw.Center(child: pw.Text(storeAddress, style: pw.TextStyle(font: _regular, fontSize: 8))),
              if (storePhone.isNotEmpty)
                pw.Center(child: pw.Text(storePhone, style: pw.TextStyle(font: _regular, fontSize: 8))),
              line(),
              pw.Text('فاتورة رقم: #$saleId', style: pw.TextStyle(font: _regular, fontSize: 9)),
              pw.Text(dateStr, style: pw.TextStyle(font: _regular, fontSize: 9)),
              line(),
              ...items.expand(
                (item) => [
                  pw.Text(item.name, style: pw.TextStyle(font: _bold, fontSize: 9)),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        '${item.quantity} × ${item.price.toStringAsFixed(2)}',
                        style: pw.TextStyle(font: _regular, fontSize: 9, color: PdfColors.grey700),
                      ),
                      pw.Text(
                        item.total.toStringAsFixed(2),
                        style: pw.TextStyle(font: _bold, fontSize: 9),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                ],
              ),
              line(height: 0.8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('المجموع', style: pw.TextStyle(font: _bold, fontSize: 13)),
                  pw.Text(
                    '${total.toStringAsFixed(2)} د.ج',
                    style: pw.TextStyle(font: _bold, fontSize: 13),
                  ),
                ],
              ),
              line(),
              pw.SizedBox(height: 6),
              pw.Center(
                child: pw.Text('شكرًا لتعاملكم معنا', style: pw.TextStyle(font: _regular, fontSize: 9)),
              ),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}
