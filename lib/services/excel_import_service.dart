import 'dart:io';
import 'package:excel/excel.dart';
import '../models/product.dart';

/// نتيجة عملية الاستيراد من ملف Excel
class ExcelImportResult {
  final List<Product> products;
  final List<String> errors;

  ExcelImportResult({required this.products, required this.errors});
}

/// فهارس الأعمدة المكتشفة تلقائيًا من صف العنوان
class _ColumnMap {
  int? name;
  int? barcode;
  int? price;
  int? purchasePrice;
  int? quantity;
  int? category;

  bool get isUsable => name != null && barcode != null && price != null;
}

class ExcelImportService {
  /// يدعم أي ترتيب للأعمدة طالما صف العنوان يحتوي على أسماء مفهومة
  /// (اسم السلعة / الباركود / سعر البيع / الكمية بالمخزون ...)
  /// وإن لم يتعرّف على صف عنوان صالح، يرجع للترتيب الافتراضي:
  /// barcode,name,price,quantity,category
  static Future<ExcelImportResult> importFromFile(File file) async {
    final bytes = await file.readAsBytes();
    return importFromBytes(bytes);
  }

  static ExcelImportResult importFromBytes(List<int> bytes) {
    final products = <Product>[];
    final errors = <String>[];
    final seenBarcodes = <String>{};

    late final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (e) {
      errors.add('تعذّرت قراءة ملف Excel ($e)');
      return ExcelImportResult(products: products, errors: errors);
    }

    if (excel.tables.isEmpty) {
      errors.add('الملف لا يحتوي على أي ورقة بيانات');
      return ExcelImportResult(products: products, errors: errors);
    }

    // نأخذ أول ورقة تحتوي فعليًا على بيانات
    Sheet? sheet;
    for (final key in excel.tables.keys) {
      final t = excel.tables[key]!;
      if (t.rows.isNotEmpty) {
        sheet = t;
        break;
      }
    }
    sheet ??= excel.tables[excel.tables.keys.first]!;
    final rows = sheet.rows;

    if (rows.isEmpty) {
      errors.add('الورقة فارغة');
      return ExcelImportResult(products: products, errors: errors);
    }

    final headerRow = rows.first.map((c) => _cellToString(c)).toList();
    final columnMap = _detectColumns(headerRow);

    int startIndex;
    final int nameIdx, barcodeIdx, priceIdx;
    final int? purchasePriceIdx, quantityIdx, categoryIdx;

    if (columnMap.isUsable) {
      // تم التعرف على الأعمدة عبر أسماء العناوين (أي ترتيب)
      startIndex = 1;
      nameIdx = columnMap.name!;
      barcodeIdx = columnMap.barcode!;
      priceIdx = columnMap.price!;
      purchasePriceIdx = columnMap.purchasePrice;
      quantityIdx = columnMap.quantity;
      categoryIdx = columnMap.category;
    } else {
      // ترتيب افتراضي: barcode,name,price,quantity,category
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
      final values = row.map((c) => _cellToString(c).trim()).toList();

      if (values.isEmpty || values.every((v) => v.isEmpty)) {
        continue; // سطر فارغ
      }

      try {
        String cellAt(int? idx) => (idx != null && idx < values.length) ? values[idx] : '';

        final barcode = cellAt(barcodeIdx);
        final name = cellAt(nameIdx);
        final priceText = cellAt(priceIdx).replaceAll(',', '.').replaceAll(' ', '');
        final price = double.tryParse(priceText);
        final purchasePriceText = cellAt(purchasePriceIdx).replaceAll(',', '.').replaceAll(' ', '');
        final purchasePrice = purchasePriceText.isEmpty ? 0.0 : (double.tryParse(purchasePriceText) ?? 0.0);
        final quantityText = cellAt(quantityIdx);
        final quantity = quantityText.isEmpty ? 0 : (int.tryParse(quantityText) ?? double.tryParse(quantityText)?.toInt() ?? 0);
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

    return ExcelImportResult(products: products, errors: errors);
  }

  /// يكتشف فهارس الأعمدة اعتمادًا على نص صف العنوان (عربي أو إنجليزي)
  static _ColumnMap _detectColumns(List<String> headers) {
    final map = _ColumnMap();

    for (int i = 0; i < headers.length; i++) {
      final h = headers[i].trim().toLowerCase();
      if (h.isEmpty) continue;

      // الباركود
      if (map.barcode == null &&
          (h.contains('باركود') || h.contains('barcode') || h.contains('كود بار') || h == 'كود')) {
        map.barcode = i;
        continue;
      }

      // اسم السلعة
      if (map.name == null && (h.contains('اسم') || h.contains('name'))) {
        map.name = i;
        continue;
      }

      // السعر: نفضّل سعر البيع دائمًا، ونحفظ سعر الشراء بشكل منفصل، ونتجاهل سعر العرض
      if (h.contains('سعر') || h.contains('price')) {
        final isPurchase = h.contains('شراء') || h.contains('purchase') || h.contains('cost') || h.contains('تكلفة');
        final isOffer = h.contains('عرض') || h.contains('offer') || h.contains('promo');
        if (isPurchase && !isOffer) {
          map.purchasePrice = i;
        } else if (!isOffer) {
          map.price = i; // سعر البيع أو سعر عام بدون تخصيص
        }
        continue;
      }

      // الكمية بالمخزون: نتجاهل كمية العرض
      if (h.contains('كمية') || h.contains('quantity') || h.contains('qty') || h.contains('مخزون') || h.contains('stock')) {
        final isOffer = h.contains('عرض') || h.contains('offer');
        if (!isOffer) {
          map.quantity = i;
        }
        continue;
      }

      // الفئة / القسم
      if (map.category == null && (h.contains('فئة') || h.contains('قسم') || h.contains('category'))) {
        map.category = i;
        continue;
      }
    }

    return map;
  }

  static String _cellToString(Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    // الصيغة الموثّقة رسميًا في أمثلة مكتبة excel نفسها لاستخراج النص:
    // print(' text: ${value.value}') حيث value هو TextCellValue.
    if (value is TextCellValue) return '${value.value}'.trim();
    if (value is IntCellValue) return value.value.toString();
    if (value is DoubleCellValue) return _formatNumber(value.value);
    if (value is BoolCellValue) return value.value.toString();
    if (value is DateCellValue) return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    if (value is DateTimeCellValue) return value.asDateTimeLocal().toIso8601String();
    return value.toString();
  }

  /// يمنع ظهور أرقام مثل 120.0 بدل 120، ويتجنب الترميز العلمي للأرقام الكبيرة (كالباركود)
  static String _formatNumber(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) {
      return v.toStringAsFixed(0);
    }
    return v.toString();
  }
}
