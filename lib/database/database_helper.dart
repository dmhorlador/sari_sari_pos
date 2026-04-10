import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sari_sari_pos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        barcode TEXT UNIQUE,
        price REAL NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        category TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE credits (
        id TEXT PRIMARY KEY,
        customer_id TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT,
        is_paid INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        paid_at TEXT,
        FOREIGN KEY (customer_id) REFERENCES customers (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id TEXT PRIMARY KEY,
        total REAL NOT NULL,
        payment_type TEXT NOT NULL,
        customer_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_items (
        id TEXT PRIMARY KEY,
        sale_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales (id)
      )
    ''');

    // Insert sample products
    await _insertSampleData(db);
  }

  Future _insertSampleData(Database db) async {
    final now = DateTime.now().toIso8601String();
    final samples = [
      {'id': 'p1', 'name': 'Coke 1.5L', 'barcode': '4800888101719', 'price': 75.0, 'stock': 24, 'category': 'Beverages', 'created_at': now},
      {'id': 'p2', 'name': 'Lucky Me Pancit Canton', 'barcode': '4800016501512', 'price': 14.0, 'stock': 50, 'category': 'Noodles', 'created_at': now},
      {'id': 'p3', 'name': 'Skyflakes Crackers', 'barcode': '4800888100002', 'price': 7.0, 'stock': 40, 'category': 'Snacks', 'created_at': now},
      {'id': 'p4', 'name': 'San Miguel Beer', 'barcode': '4800888200001', 'price': 65.0, 'stock': 30, 'category': 'Beverages', 'created_at': now},
      {'id': 'p5', 'name': 'Mang Tomas Sarsa', 'barcode': '4800888300001', 'price': 35.0, 'stock': 20, 'category': 'Condiments', 'created_at': now},
      {'id': 'p6', 'name': 'Eden Cheese 165g', 'barcode': '4800888400001', 'price': 55.0, 'stock': 15, 'category': 'Dairy', 'created_at': now},
      {'id': 'p7', 'name': 'Chippy BBQ', 'barcode': '4800888500001', 'price': 12.0, 'stock': 60, 'category': 'Snacks', 'created_at': now},
      {'id': 'p8', 'name': 'Tanduay Ice', 'barcode': '4800888600001', 'price': 55.0, 'stock': 24, 'category': 'Beverages', 'created_at': now},
    ];
    for (final p in samples) {
      await db.insert('products', p);
    }

    // Sample customers
    await db.insert('customers', {'id': 'c1', 'name': 'Ate Nena', 'phone': '09171234567', 'created_at': now});
    await db.insert('customers', {'id': 'c2', 'name': 'Kuya Ben', 'phone': '09281234567', 'created_at': now});
    await db.insert('customers', {'id': 'c3', 'name': 'Lola Caring', 'phone': '', 'created_at': now});
  }

  // ── PRODUCTS ──────────────────────────────────────────────
  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final result = await db.query('products', orderBy: 'name ASC');
    return result.map((e) => Product.fromMap(e)).toList();
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final result = await db.query('products', where: 'barcode = ?', whereArgs: [barcode]);
    if (result.isEmpty) return null;
    return Product.fromMap(result.first);
  }

  Future<Product?> getProductById(String id) async {
    final db = await database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    return Product.fromMap(result.first);
  }

  Future<void> insertProduct(Product product) async {
    final db = await database;
    await db.insert('products', product.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateProduct(Product product) async {
    final db = await database;
    await db.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
  }

  Future<void> deleteProduct(String id) async {
    final db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStock(String productId, int newStock) async {
    final db = await database;
    await db.update('products', {'stock': newStock}, where: 'id = ?', whereArgs: [productId]);
  }

  // ── CUSTOMERS ──────────────────────────────────────────────
  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final result = await db.query('customers', orderBy: 'name ASC');
    return result.map((e) => Customer.fromMap(e)).toList();
  }

  Future<void> insertCustomer(Customer customer) async {
    final db = await database;
    await db.insert('customers', customer.toMap());
  }

  Future<void> deleteCustomer(String id) async {
    final db = await database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
    await db.delete('credits', where: 'customer_id = ?', whereArgs: [id]);
  }

  // ── CREDITS ──────────────────────────────────────────────
  Future<List<Credit>> getCreditsForCustomer(String customerId) async {
    final db = await database;
    final result = await db.query('credits',
        where: 'customer_id = ?', whereArgs: [customerId], orderBy: 'created_at DESC');
    return result.map((e) => Credit.fromMap(e)).toList();
  }

  Future<double> getTotalUnpaidCredit(String customerId) async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT SUM(amount) as total FROM credits WHERE customer_id = ? AND is_paid = 0',
        [customerId]);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> insertCredit(Credit credit) async {
    final db = await database;
    await db.insert('credits', credit.toMap());
  }

  Future<void> markCreditPaid(String creditId) async {
    final db = await database;
    await db.update('credits',
        {'is_paid': 1, 'paid_at': DateTime.now().toIso8601String()},
        where: 'id = ?', whereArgs: [creditId]);
  }

  Future<void> markAllCreditsForCustomerPaid(String customerId) async {
    final db = await database;
    await db.update('credits',
        {'is_paid': 1, 'paid_at': DateTime.now().toIso8601String()},
        where: 'customer_id = ? AND is_paid = 0', whereArgs: [customerId]);
  }

  // ── SALES ──────────────────────────────────────────────
  Future<void> insertSale(Sale sale, List<SaleItem> items) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('sales', sale.toMap());
      for (final item in items) {
        await txn.insert('sale_items', item.toMap());
        // Deduct stock
        await txn.rawUpdate(
            'UPDATE products SET stock = stock - ? WHERE id = ?',
            [item.quantity, item.productId]);
      }
    });
  }

  Future<List<Sale>> getSalesForDate(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day).toIso8601String();
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59).toIso8601String();
    final result = await db.query('sales',
        where: 'created_at BETWEEN ? AND ?',
        whereArgs: [start, end],
        orderBy: 'created_at DESC');
    return result.map((e) => Sale.fromMap(e)).toList();
  }

  Future<List<SaleItem>> getSaleItems(String saleId) async {
    final db = await database;
    final result = await db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
    return result.map((e) => SaleItem.fromMap(e)).toList();
  }

  Future<DailySummary> getDailySummary(DateTime date) async {
    final db = await database;
    final start = DateTime(date.year, date.month, date.day).toIso8601String();
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59).toIso8601String();

    final totals = await db.rawQuery('''
      SELECT 
        COUNT(*) as count,
        SUM(total) as revenue,
        SUM(CASE WHEN payment_type = 'cash' THEN total ELSE 0 END) as cash_total,
        SUM(CASE WHEN payment_type = 'credit' THEN total ELSE 0 END) as credit_total
      FROM sales WHERE created_at BETWEEN ? AND ?
    ''', [start, end]);

    final topItems = await db.rawQuery('''
      SELECT si.product_name, SUM(si.quantity) as qty, SUM(si.subtotal) as revenue
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      WHERE s.created_at BETWEEN ? AND ?
      GROUP BY si.product_name
      ORDER BY qty DESC
      LIMIT 5
    ''', [start, end]);

    final row = totals.first;
    return DailySummary(
      date: date,
      transactionCount: (row['count'] as int?) ?? 0,
      totalRevenue: (row['revenue'] as num?)?.toDouble() ?? 0.0,
      cashTotal: (row['cash_total'] as num?)?.toDouble() ?? 0.0,
      creditTotal: (row['credit_total'] as num?)?.toDouble() ?? 0.0,
      topItems: topItems.map((e) => TopItem(
        name: e['product_name'] as String,
        qty: (e['qty'] as int?) ?? 0,
        revenue: (e['revenue'] as num?)?.toDouble() ?? 0.0,
      )).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> getLast7DaysSales() async {
    final db = await database;
    final results = <Map<String, dynamic>>[];
    for (int i = 6; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));
      final summary = await getDailySummary(date);
      results.add({'date': date, 'total': summary.totalRevenue});
    }
    return results;
  }
}
