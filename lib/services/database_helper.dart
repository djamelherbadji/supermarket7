import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import '../models/cart_item.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'supermarket.db');

    return openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE products (
            barcode TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            price REAL NOT NULL,
            purchase_price REAL NOT NULL DEFAULT 0,
            quantity INTEGER NOT NULL DEFAULT 0,
            category TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE sales (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            total REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE sale_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sale_id INTEGER NOT NULL,
            barcode TEXT NOT NULL,
            name TEXT NOT NULL,
            price REAL NOT NULL,
            purchase_price REAL NOT NULL DEFAULT 0,
            quantity INTEGER NOT NULL,
            FOREIGN KEY (sale_id) REFERENCES sales (id)
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE products ADD COLUMN purchase_price REAL NOT NULL DEFAULT 0');
          await db.execute('ALTER TABLE sale_items ADD COLUMN purchase_price REAL NOT NULL DEFAULT 0');
        }
      },
    );
  }

  // ---------------- المنتجات ----------------

  Future<int> insertOrUpdateProduct(Product product) async {
    final db = await database;
    return db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// استيراد دفعة من المنتجات (يستخدم في استيراد CSV) - أسرع بكثير من الإدراج واحدًا واحدًا
  Future<void> insertProductsBatch(List<Product> products) async {
    final db = await database;
    final batch = db.batch();
    for (final p in products) {
      batch.insert(
        'products',
        p.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Product>> getAllProducts({String query = ''}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;
    if (query.isEmpty) {
      maps = await db.query('products', orderBy: 'name ASC');
    } else {
      maps = await db.query(
        'products',
        where: 'name LIKE ? OR barcode LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'name ASC',
      );
    }
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
    );
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<int> deleteProduct(String barcode) async {
    final db = await database;
    return db.delete('products', where: 'barcode = ?', whereArgs: [barcode]);
  }

  Future<int> updateProductQuantity(String barcode, int newQuantity) async {
    final db = await database;
    return db.update(
      'products',
      {'quantity': newQuantity},
      where: 'barcode = ?',
      whereArgs: [barcode],
    );
  }

  Future<void> deleteAllProducts() async {
    final db = await database;
    await db.delete('products');
  }

  Future<int> getProductsCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as c FROM products');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ---------------- المبيعات ----------------

  /// تسجيل عملية بيع كاملة (السلة) وخصم الكميات من المخزون
  Future<int> recordSale(List<CartItem> items) async {
    final db = await database;
    final total = items.fold<double>(0, (sum, item) => sum + item.total);

    return db.transaction((txn) async {
      final saleId = await txn.insert('sales', {
        'date': DateTime.now().toIso8601String(),
        'total': total,
      });

      for (final item in items) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'barcode': item.product.barcode,
          'name': item.product.name,
          'price': item.product.price,
          'purchase_price': item.product.purchasePrice,
          'quantity': item.quantity,
        });

        final newQty = item.product.quantity - item.quantity;
        await txn.update(
          'products',
          {'quantity': newQty < 0 ? 0 : newQty},
          where: 'barcode = ?',
          whereArgs: [item.product.barcode],
        );
      }

      return saleId;
    });
  }

  Future<List<Map<String, dynamic>>> getAllSales() async {
    final db = await database;
    return db.query('sales', orderBy: 'date DESC');
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    final db = await database;
    return db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
  }

  Future<double> getTodayTotal() async {
    final db = await database;
    final todayStart = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      "SELECT SUM(total) as s FROM sales WHERE date LIKE ?",
      ['$todayStart%'],
    );
    final value = result.first['s'];
    return value == null ? 0.0 : (value as num).toDouble();
  }

  // ---------------- الإحصائيات ----------------

  Future<double> getSalesTotalSince(DateTime since) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(total) as s FROM sales WHERE date >= ?',
      [since.toIso8601String()],
    );
    final value = result.first['s'];
    return value == null ? 0.0 : (value as num).toDouble();
  }

  /// إجمالي الربح (سعر البيع - سعر الشراء) منذ تاريخ معين
  Future<double> getProfitSince(DateTime since) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT SUM((si.price - si.purchase_price) * si.quantity) as p
      FROM sale_items si
      INNER JOIN sales s ON s.id = si.sale_id
      WHERE s.date >= ?
      ''',
      [since.toIso8601String()],
    );
    final value = result.first['p'];
    return value == null ? 0.0 : (value as num).toDouble();
  }

  Future<int> getSalesCountSince(DateTime since) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as c FROM sales WHERE date >= ?',
      [since.toIso8601String()],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// أفضل المنتجات مبيعًا (حسب الكمية المباعة)
  Future<List<Map<String, dynamic>>> getTopProducts({int limit = 5}) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT name, SUM(quantity) as totalQty, SUM(price * quantity) as totalRevenue
      FROM sale_items
      GROUP BY barcode, name
      ORDER BY totalQty DESC
      LIMIT ?
      ''',
      [limit],
    );
  }

  /// إجمالي المبيعات يوميًا لآخر N يوم (لعرضها كرسم بياني)
  Future<List<Map<String, dynamic>>> getDailySalesLastNDays(int days) async {
    final db = await database;
    final since = DateTime.now().subtract(Duration(days: days - 1));
    final sinceStart = DateTime(since.year, since.month, since.day);
    return db.rawQuery(
      '''
      SELECT substr(date, 1, 10) as day, SUM(total) as total
      FROM sales
      WHERE date >= ?
      GROUP BY day
      ORDER BY day ASC
      ''',
      [sinceStart.toIso8601String()],
    );
  }

  /// المنتجات التي أوشك مخزونها على النفاد
  Future<List<Product>> getLowStockProducts({int threshold = 5}) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'quantity <= ?',
      whereArgs: [threshold],
      orderBy: 'quantity ASC',
    );
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  // ---------------- تحديث المخزون ----------------

  /// إضافة كمية إلى المخزون الحالي لمنتج (تجديد المخزون)
  /// يُرجع المنتج بعد التحديث، أو null إذا لم يوجد المنتج
  Future<Product?> addStock(String barcode, int addedQuantity) async {
    final current = await getProductByBarcode(barcode);
    if (current == null) return null;

    final newQuantity = current.quantity + addedQuantity;
    await updateProductQuantity(barcode, newQuantity);
    return current.copyWith(quantity: newQuantity);
  }
}
