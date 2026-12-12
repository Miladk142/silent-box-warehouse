import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../models/category.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'silent_box_warehouse.db');
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL, color TEXT NOT NULL)');
    await db.execute('CREATE TABLE products (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, part_number TEXT NOT NULL, category_id INTEGER NOT NULL, quantity INTEGER NOT NULL DEFAULT 0, min_quantity INTEGER NOT NULL DEFAULT 5, purchase_price REAL NOT NULL DEFAULT 0, supplier TEXT, unit TEXT DEFAULT \'عدد\', location TEXT, created_at TEXT NOT NULL, FOREIGN KEY (category_id) REFERENCES categories (id))');
    await db.execute('CREATE TABLE transactions (id INTEGER PRIMARY KEY AUTOINCREMENT, product_id INTEGER NOT NULL, type TEXT NOT NULL, quantity INTEGER NOT NULL, silent_box_code TEXT, recipient_name TEXT, driver_name TEXT, notes TEXT, date TEXT NOT NULL, FOREIGN KEY (product_id) REFERENCES products (id))');
    for (var cat in Category.defaultCategories()) {
      await db.insert('categories', cat.toMap());
    }
  }

  Future<List<Category>> getCategories() async {
    final db = await database;
    final maps = await db.query('categories');
    return maps.map((m) => Category.fromMap(m)).toList();
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  Future<List<Product>> getProducts({String? search, int? categoryId}) async {
    final db = await database;
    String where = '1=1';
    List<dynamic> whereArgs = [];
    if (search != null && search.isNotEmpty) {
      where += ' AND (name LIKE ? OR part_number LIKE ?)';
      whereArgs.addAll(['%$search%', '%$search%']);
    }
    if (categoryId != null) {
      where += ' AND category_id = ?';
      whereArgs.add(categoryId);
    }
    final maps = await db.query('products', where: where, whereArgs: whereArgs, orderBy: 'name ASC');
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<Product?> getProduct(int id) async {
    final db = await database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Product>> getLowStockProducts() async {
    final db = await database;
    final maps = await db.rawQuery('SELECT * FROM products WHERE quantity <= min_quantity ORDER BY quantity ASC');
    return maps.map((m) => Product.fromMap(m)).toList();
  }

  Future<int> insertTransaction(Transaction transaction) async {
    final db = await database;
    final id = await db.insert('transactions', transaction.toMap());
    final product = await getProduct(transaction.productId);
    if (product != null) {
      final newQty = transaction.type == TransactionType.inStock
          ? product.quantity + transaction.quantity
          : product.quantity - transaction.quantity;
      await updateProduct(Product(
        id: product.id, name: product.name, partNumber: product.partNumber,
        categoryId: product.categoryId, quantity: newQty, minQuantity: product.minQuantity,
        purchasePrice: product.purchasePrice, supplier: product.supplier,
        unit: product.unit, location: product.location, createdAt: product.createdAt));
    }
    return id;
  }

  Future<List<Transaction>> getTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'date DESC');
    return maps.map((m) => Transaction.fromMap(m)).toList();
  }

  Future<Map<String, dynamic>> getStats() async {
    final db = await database;
    final products = await db.rawQuery('SELECT COUNT(*) as count, SUM(quantity) as total, SUM(quantity * purchase_price) as value FROM products');
    final lowStock = await getLowStockProducts();
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayTx = await db.rawQuery("SELECT COUNT(*) as count FROM transactions WHERE date >= ?", [todayStart.toIso8601String()]);
    return {
      'totalProducts': products.first['count'] ?? 0,
      'totalQuantity': products.first['total'] ?? 0,
      'totalValue': products.first['value'] ?? 0.0,
      'lowStockCount': lowStock.length,
      'todayTransactions': todayTx.first['count'] ?? 0,
    };
  }
}
