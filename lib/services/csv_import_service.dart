import 'dart:io';
import 'package:csv/csv.dart';
import '../models/product.dart';

/// نتيجة عملية الاستيراد
class CsvImportResult {
  final List<Product> products;
  final List<String> errors;

  CsvImportResult({required this.products, required this.errors});
}

class _ColumnMap {
  int? name;
  int? barcode;
  int? price;
  int? purchasePrice;
  int? quantity;
  int? category;

  bool get isUsable => name != null && barcode != null && price != null;
}

class CsvImportService {
  /// يكتشف الأعمدة تلقائيًا من صف العنوان (بأي ترتيب)، وإن تعذّر ذلك
  /// يعتمد الترتيب الافتراضي: barcode,name,price,quantity,category
  static Future<CsvImportResult> importFromFile(File file) async {
    final content = await file.readAsString();
    return importFromString(content);
  }

  static CsvImportResult importFromString(String content) {
    final rows = const CsvToListConverter(
      eol: '\n',
      shouldParseNumbers: false,
    ).convert(content, fieldDelimiter: _detectDelimiter(content));

    final products = <Product>[];
    final errors = <String>[];
    final seenBarcodes = <String>{};

    if (rows.isEmpty) {
      errors.add('الملف فارغ');
      return CsvImportResult(products: products, errors: errors);
    }

    final headerRow = rows.first.map((e) => e.toString()).toList();
    final columnMap = _detectColumns(headerRow);

    int startIndex;
    final int nameIdx, barcodeIdx, priceIdx;
    final int? purchasePriceIdx, quantityIdx, categoryIdx;

    if (columnMap.isUsable) {
      startIndex = 1;
      nameIdx = columnMap.name!;
      barcodeIdx = columnMap.barcode!;
      priceIdx = columnMap.price!;
      purchasePriceIdx = columnMap.purchasePrice;
      quantityIdx = columnMap.quantity;
      categoryIdx = columnMap.category;
    } else {
      final looksLikeHeader = headerRow.any((h) {
        final low = h.toLowerCase();
        return low.contains('barcode') || low.contains('name') || low.contains('كود') || low.contains('اسم');
      });
      startIndex = looksLikeHeader ? 1 : 0;
      barcodeIdx = 0;
      nameIdx = 1;
      priceIdx = 2;
      purchasePriceIdx = null;
      quantityIdx = 3;
      categoryIdx = 4;
    }

    for (int i = startIndex; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty || row.every((c) => c.toString().trim().isEmpty)) {
        continue; // سطر فارغ
      }
      try {
        String cellAt(int? idx) => (idx != null && idx < row.length) ? row[idx].toString().trim() : '';

        final barcode = cellAt(barcodeIdx);
        final name = cellAt(nameIdx);
        final price = double.tryParse(cellAt(priceIdx).replaceAll(',', '.').replaceAll(' ', ''));
        final purchaseText = cellAt(purchasePriceIdx).replaceAll(',', '.').replaceAll(' ', '');
        final purchasePrice = purchaseText.isEmpty ? 0.0 : (double.tryParse(purchaseText) ?? 0.0);
        final quantityText = cellAt(quantityIdx);
        final quantity = quantityText.isEmpty ? 0 : (int.tryParse(quantityText) ?? 0);
        final category = cellAt(categoryIdx);

        if (barcode.isEmpty) {
          errors.add('السطر ${i + 1}: الباركود فارغ (تم تجاهله)');
          continue;
        }
        if (price == null) {
          errors.add('السطر ${i + 1}: السعر غير صالح (تم تجاهله)');
          continue;
        }
        if (!seenBarcodes.add(barcode)) {
          errors.add('السطر ${i + 1}: باركود مكرر ($barcode) - تم إبقاء أول ظهور فقط');
          continue;
        }

        products.add(Product(
          barcode: barcode,
          name: name.isEmpty ? 'منتج بدون اسم' : name,
          price: price,
          purchasePrice: purchasePrice,
          quantity: quantity,
          category: category,
        ));
      } catch (e) {
        errors.add('السطر ${i + 1}: خطأ في القراءة ($e)');
      }
    }

    return CsvImportResult(products: products, errors: errors);
  }

  static _ColumnMap _detectColumns(List<String> headers) {
    final map = _ColumnMap();
    for (int i = 0; i < headers.length; i++) {
      final h = headers[i].trim().toLowerCase();
      if (h.isEmpty) continue;

      if (map.barcode == null &&
          (h.contains('باركود') || h.contains('barcode') || h.contains('كود بار') || h == 'كود')) {
        map.barcode = i;
        continue;
      }
      if (map.name == null && (h.contains('اسم') || h.contains('name'))) {
        map.name = i;
        continue;
      }
      if (h.contains('سعر') || h.contains('price')) {
        final isPurchase = h.contains('شراء') || h.contains('purchase') || h.contains('cost') || h.contains('تكلفة');
        final isOffer = h.contains('عرض') || h.contains('offer') || h.contains('promo');
        if (isPurchase && !isOffer) {
          map.purchasePrice = i;
        } else if (!isOffer) {
          map.price = i;
        }
        continue;
      }
      if (h.contains('كمية') || h.contains('quantity') || h.contains('qty') || h.contains('مخزون') || h.contains('stock')) {
        final isOffer = h.contains('عرض') || h.contains('offer');
        if (!isOffer) map.quantity = i;
        continue;
      }
      if (map.category == null && (h.contains('فئة') || h.contains('قسم') || h.contains('category'))) {
        map.category = i;
        continue;
      }
    }
    return map;
  }

  static String _detectDelimiter(String content) {
    final firstLine = content.split('\n').first;
    if (firstLine.contains(';')) return ';';
    if (firstLine.contains('\t')) return '\t';
    return ',';
  }
}
