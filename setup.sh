#!/bin/bash
echo "🔧 ساخت فایل‌های پروژه..."

# pubspec.yaml
cat > pubspec.yaml << 'EOF'
name: silent_box_warehouse
description: برنامه انبارداری سایلنت‌باکس ماینر
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.6
  sqflite: ^2.3.0
  path_provider: ^2.1.1
  intl: ^0.19.0
  flutter_localizations:
    sdk: flutter
  shared_preferences: ^2.2.2
  path: ^1.8.3

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
EOF

# ساخت پوشه‌ها
mkdir -p lib/models lib/database lib/screens

# models/category.dart
cat > lib/models/category.dart << 'EOF'
class Category {
  final int? id;
  final String name;
  final String icon;
  final String color;

  Category({this.id, required this.name, required this.icon, required this.color});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'icon': icon, 'color': color};
  factory Category.fromMap(Map<String, dynamic> map) => Category(
    id: map['id'], name: map['name'], icon: map['icon'], color: map['color']);

  static List<Category> defaultCategories() => [
    Category(id: 1, name: 'کلید مینیاتوری و برق', icon: 'electric_bolt', color: '#FFC107'),
    Category(id: 2, name: 'فیوز و کنتاکتور', icon: 'electrical_services', color: '#F44336'),
    Category(id: 3, name: 'سیم و کابل', icon: 'cable', color: '#795548'),
    Category(id: 4, name: 'ترمینال و اتصالات', icon: 'settings_input_component', color: '#607D8B'),
    Category(id: 5, name: 'ریل و تجهیزات برق', icon: 'view_column', color: '#9E9E9E'),
    Category(id: 6, name: 'فن و تهویه', icon: 'air', color: '#03A9F4'),
    Category(id: 7, name: 'توری و فیلتر فن', icon: 'grid_on', color: '#00BCD4'),
    Category(id: 8, name: 'پمپ آب', icon: 'water_drop', color: '#2196F3'),
    Category(id: 9, name: 'شیلنگ و اتصالات آب', icon: 'plumbing', color: '#009688'),
    Category(id: 10, name: 'شیر برقی', icon: 'toggle_on', color: '#3F51B5'),
    Category(id: 11, name: 'فیلتر و مخزن آب', icon: 'filter_alt', color: '#4CAF50'),
    Category(id: 12, name: 'بدنه و شاسی', icon: 'view_in_ar', color: '#455A64'),
    Category(id: 13, name: 'عایق صوتی', icon: 'volume_off', color: '#673AB7'),
    Category(id: 14, name: 'پیچ و مهره', icon: 'hardware', color: '#9C27B0'),
    Category(id: 15, name: 'لرزه‌گیر', icon: 'waves', color: '#E91E63'),
    Category(id: 16, name: 'سایر قطعات', icon: 'category', color: '#FF5722'),
  ];
}
EOF

# models/product.dart
cat > lib/models/product.dart << 'EOF'
class Product {
  final int? id;
  final String name;
  final String partNumber;
  final int categoryId;
  final int quantity;
  final int minQuantity;
  final double purchasePrice;
  final String supplier;
  final String unit;
  final String? location;
  final DateTime createdAt;

  Product({this.id, required this.name, required this.partNumber, required this.categoryId,
    required this.quantity, this.minQuantity = 5, required this.purchasePrice,
    this.supplier = '', this.unit = 'عدد', this.location, required this.createdAt});

  Map<String, dynamic> toMap() => {
    'id': id, 'name': name, 'part_number': partNumber, 'category_id': categoryId,
    'quantity': quantity, 'min_quantity': minQuantity, 'purchase_price': purchasePrice,
    'supplier': supplier, 'unit': unit, 'location': location, 'created_at': createdAt.toIso8601String()};

  factory Product.fromMap(Map<String, dynamic> map) => Product(
    id: map['id'], name: map['name'], partNumber: map['part_number'],
    categoryId: map['category_id'], quantity: map['quantity'],
    minQuantity: map['min_quantity'] ?? 5, purchasePrice: (map['purchase_price'] ?? 0).toDouble(),
    supplier: map['supplier'] ?? '', unit: map['unit'] ?? 'عدد',
    location: map['location'], createdAt: DateTime.parse(map['created_at']));

  double get totalValue => quantity * purchasePrice;
  bool get isLowStock => quantity <= minQuantity;
}
EOF

# models/transaction.dart
cat > lib/models/transaction.dart << 'EOF'
enum TransactionType { inStock, outStock }

class Transaction {
  final int? id;
  final int productId;
  final TransactionType type;
  final int quantity;
  final String? silentBoxCode;
  final String? recipientName;
  final String? driverName;
  final String? notes;
  final DateTime date;

  Transaction({this.id, required this.productId, required this.type, required this.quantity,
    this.silentBoxCode, this.recipientName, this.driverName, this.notes, required this.date});

  Map<String, dynamic> toMap() => {
    'id': id, 'product_id': productId,
    'type': type == TransactionType.inStock ? 'in' : 'out',
    'quantity': quantity, 'silent_box_code': silentBoxCode,
    'recipient_name': recipientName, 'driver_name': driverName,
    'notes': notes, 'date': date.toIso8601String()};

  factory Transaction.fromMap(Map<String, dynamic> map) => Transaction(
    id: map['id'], productId: map['product_id'],
    type: map['type'] == 'in' ? TransactionType.inStock : TransactionType.outStock,
    quantity: map['quantity'], silentBoxCode: map['silent_box_code'],
    recipientName: map['recipient_name'], driverName: map['driver_name'],
    notes: map['notes'], date: DateTime.parse(map['date']));
}
EOF

# database/database_helper.dart
cat > lib/database/database_helper.dart << 'EOF'
import 'package:sqflite/sqflite.dart';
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
EOF

# screens/dashboard_screen.dart
cat > lib/screens/dashboard_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/product.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = DatabaseHelper();
  Map<String, dynamic> _stats = {};
  List<Product> _lowStock = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _loadData(); }

  Future<void> _loadData() async {
    final stats = await _db.getStats();
    final low = await _db.getLowStockProducts();
    setState(() { _stats = stats; _lowStock = low; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      appBar: AppBar(title: const Text('داشبورد انبار'), actions: [
        IconButton(icon: const Icon(Icons.refresh), onPressed: () { setState(() => _loading = true); _loadData(); }),
      ]),
      body: RefreshIndicator(onRefresh: _loadData, child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF0891B2)]),
          borderRadius: BorderRadius.circular(16)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('انبار سایلنت‌باکس ماینر', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('مدیریت قطعات و تجهیزات سایلنت‌باکس', style: TextStyle(color: Colors.white, fontSize: 14)),
          ])),
        const SizedBox(height: 16),
        GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, children: [
          _statCard('تعداد اقلام', '${_stats['totalProducts']}', Icons.inventory_2, Colors.blue),
          _statCard('موجودی کل', '${_stats['totalQuantity']}', Icons.widgets, Colors.green),
          _statCard('ارزش انبار', _fmt(_stats['totalValue'] ?? 0), Icons.attach_money, Colors.purple),
          _statCard('تراکنش امروز', '${_stats['todayTransactions']}', Icons.swap_horiz, Colors.orange),
        ]),
        const SizedBox(height: 24),
        if (_lowStock.isNotEmpty) ...[
          Row(children: [const Icon(Icons.warning_amber_rounded, color: Colors.orange), const SizedBox(width: 8), Text('هشدار کمبود موجودی (${_lowStock.length} قلم)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
          const SizedBox(height: 12),
          ..._lowStock.take(5).map((p) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
            leading: CircleAvatar(backgroundColor: Colors.orange.shade100, child: Icon(Icons.warning, color: Colors.orange.shade800)),
            title: Text(p.name), subtitle: Text('کد: ${p.partNumber}'),
            trailing: Text('${p.quantity}', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 20)),
          ))),
        ],
      ])),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 28), const SizedBox(height: 12),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4), Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ]));
  }

  String _fmt(num price) => price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
}
EOF

# screens/products_screen.dart
cat > lib/screens/products_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/product.dart';
import 'add_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _db = DatabaseHelper();
  final _search = TextEditingController();
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); _search.addListener(_load); }

  Future<void> _load() async {
    final list = await _db.getProducts(search: _search.text);
    setState(() { _products = list; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قطعات انبار'), bottom: PreferredSize(preferredSize: const Size.fromHeight(60),
        child: Padding(padding: const EdgeInsets.all(8), child: TextField(controller: _search,
          decoration: InputDecoration(hintText: 'جست‌وجو بر اساس نام یا کد...', prefixIcon: const Icon(Icons.search),
            filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), contentPadding: const EdgeInsets.symmetric(vertical: 0)))))),
      floatingActionButton: FloatingActionButton.extended(onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
        _load();
      }, icon: const Icon(Icons.add), label: const Text('قطعه جدید')),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _products.isEmpty ? const Center(child: Text('قطعه‌ای ثبت نشده است'))
        : ListView.builder(padding: const EdgeInsets.only(bottom: 80), itemCount: _products.length,
            itemBuilder: (c, i) => _buildProductCard(_products[i])),
    );
  }

  Widget _buildProductCard(Product p) {
    return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: ListTile(contentPadding: const EdgeInsets.all(12),
      leading: CircleAvatar(backgroundColor: p.isLowStock ? Colors.red.shade100 : Colors.blue.shade100,
        child: Icon(p.isLowStock ? Icons.warning : Icons.inventory_2, color: p.isLowStock ? Colors.red : Colors.blue)),
      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('کد: ${p.partNumber}'), Text('موجودی: ${p.quantity} ${p.unit} • قیمت: ${_fmt(p.purchasePrice)} تومان'),
      ]),
      trailing: PopupMenuButton(itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('ویرایش')),
        const PopupMenuItem(value: 'delete', child: Text('حذف', style: TextStyle(color: Colors.red))),
      ], onSelected: (v) async {
        if (v == 'delete') {
          final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
            title: const Text('حذف قطعه'), content: Text('آیا از حذف "${p.name}" مطمئنید؟'),
            actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف', style: TextStyle(color: Colors.red)))]));
          if (confirm == true) { await _db.deleteProduct(p.id!); _load(); }
        } else if (v == 'edit') {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(product: p)));
          _load();
        }
      })));
  }

  String _fmt(num n) => n.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
}
EOF

# screens/add_product_screen.dart
cat > lib/screens/add_product_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/product.dart';
import '../models/category.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;
  const AddProductScreen({super.key, this.product});
  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _form = GlobalKey<FormState>();
  final _db = DatabaseHelper();
  final _name = TextEditingController();
  final _partNo = TextEditingController();
  final _qty = TextEditingController(text: '0');
  final _minQty = TextEditingController(text: '5');
  final _price = TextEditingController(text: '0');
  final _supplier = TextEditingController();
  final _unit = TextEditingController(text: 'عدد');
  final _location = TextEditingController();
  List<Category> _categories = [];
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    if (widget.product != null) {
      final p = widget.product!;
      _name.text = p.name; _partNo.text = p.partNumber;
      _qty.text = p.quantity.toString(); _minQty.text = p.minQuantity.toString();
      _price.text = p.purchasePrice.toString(); _supplier.text = p.supplier;
      _unit.text = p.unit; _location.text = p.location ?? '';
      _selectedCategoryId = p.categoryId;
    }
  }

  Future<void> _loadCategories() async {
    final cats = await _db.getCategories();
    setState(() { _categories = cats; _selectedCategoryId ??= cats.isNotEmpty ? cats.first.id : null; });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_selectedCategoryId == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('دسته‌بندی را انتخاب کنید'))); return; }
    final product = Product(id: widget.product?.id, name: _name.text.trim(), partNumber: _partNo.text.trim(),
      categoryId: _selectedCategoryId!, quantity: int.tryParse(_qty.text) ?? 0,
      minQuantity: int.tryParse(_minQty.text) ?? 5, purchasePrice: double.tryParse(_price.text.replaceAll(',', '')) ?? 0,
      supplier: _supplier.text.trim(), unit: _unit.text.trim(), location: _location.text.trim(),
      createdAt: widget.product?.createdAt ?? DateTime.now());
    if (widget.product == null) { await _db.insertProduct(product); } else { await _db.updateProduct(product); }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(widget.product == null ? 'افزودن قطعه جدید' : 'ویرایش قطعه')),
      body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
        _field('نام قطعه *', _name, Icons.label, required: true),
        _field('کد فنی / پارت نامبر *', _partNo, Icons.tag, required: true),
        DropdownButtonFormField<int>(value: _selectedCategoryId, decoration: const InputDecoration(labelText: 'دسته‌بندی *', prefixIcon: Icon(Icons.category)),
          items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
          onChanged: (v) => setState(() => _selectedCategoryId = v)),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: _numField('موجودی', _qty, Icons.numbers)), const SizedBox(width: 8), Expanded(child: _numField('حداقل موجودی', _minQty, Icons.warning_amber))]),
        const SizedBox(height: 12),
        _field('واحد شمارش', _unit, Icons.straighten),
        _field('قیمت خرید (تومان)', _price, Icons.attach_money),
        _field('فروشنده / تأمین‌کننده', _supplier, Icons.store),
        _field('محل نگهداری در انبار', _location, Icons.place),
        const SizedBox(height: 24),
        ElevatedButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('ذخیره', style: TextStyle(fontSize: 16)),
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16))),
      ])));
  }

  Widget _field(String label, TextEditingController c, IconData icon, {bool required = false}) {
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: c,
      validator: required ? (v) => v == null || v.isEmpty ? 'الزامی است' : null : null,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), border: const OutlineInputBorder())));
  }

  Widget _numField(String label, TextEditingController c, IconData icon) {
    return TextFormField(controller: c, keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), border: const OutlineInputBorder()));
  }
}
EOF

# screens/transactions_screen.dart
cat > lib/screens/transactions_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/product.dart';
import '../models/transaction.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _db = DatabaseHelper();
  List<Transaction> _transactions = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final list = await _db.getTransactions();
    setState(() { _transactions = list; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('تراکنش‌های انبار')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _showAddDialog, icon: const Icon(Icons.add), label: const Text('تراکنش جدید')),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _transactions.isEmpty ? const Center(child: Text('تراکنشی ثبت نشده'))
        : ListView.builder(padding: const EdgeInsets.only(bottom: 80), itemCount: _transactions.length,
            itemBuilder: (c, i) => _buildTxCard(_transactions[i])));
  }

  Future<void> _showAddDialog() async {
    final products = await _db.getProducts();
    if (products.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ابتدا یک قطعه ثبت کنید'))); return; }
    showDialog(context: context, builder: (_) => _AddTransactionDialog(products: products, onDone: _load));
  }

  Widget _buildTxCard(Transaction t) {
    final isIn = t.type == TransactionType.inStock;
    return FutureBuilder<Product?>(future: _db.getProduct(t.productId), builder: (c, snap) {
      final p = snap.data;
      return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: ListTile(
        leading: CircleAvatar(backgroundColor: isIn ? Colors.green.shade100 : Colors.red.shade100,
          child: Icon(isIn ? Icons.arrow_downward : Icons.arrow_upward, color: isIn ? Colors.green : Colors.red)),
        title: Text(p?.name ?? '—'),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (t.silentBoxCode != null && t.silentBoxCode!.isNotEmpty) Text('سایلنت‌باکس: ${t.silentBoxCode}'),
          if (t.recipientName != null && t.recipientName!.isNotEmpty) Text('تحویل‌گیرنده: ${t.recipientName}'),
          Text('${t.date.year}/${t.date.month.toString().padLeft(2, '0')}/${t.date.day.toString().padLeft(2, '0')} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 11)),
        ]),
        trailing: Text('${isIn ? '+' : '-'}${t.quantity}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isIn ? Colors.green : Colors.red)),
      ));
    });
  }
}

extension _TxDate on Transaction {
  int get hour => date.hour;
  int get minute => date.minute;
}

class _AddTransactionDialog extends StatefulWidget {
  final List<Product> products;
  final VoidCallback onDone;
  const _AddTransactionDialog({required this.products, required this.onDone});
  @override
  State<_AddTransactionDialog> createState() => _AddTransactionDialogState();
}

class _AddTransactionDialogState extends State<_AddTransactionDialog> {
  final _db = DatabaseHelper();
  Product? _selected;
  TransactionType _type = TransactionType.inStock;
  final _qty = TextEditingController(text: '1');
  final _boxCode = TextEditingController();
  final _recipient = TextEditingController();
  final _driver = TextEditingController();
  final _notes = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(title: const Text('ثبت تراکنش جدید'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      DropdownButtonFormField<Product>(value: _selected, decoration: const InputDecoration(labelText: 'قطعه'),
        items: widget.products.map((p) => DropdownMenuItem(value: p, child: Text('${p.name} (${p.quantity})'))).toList(),
        onChanged: (v) => setState(() => _selected = v)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: ChoiceChip(label: const Text('ورود'), selected: _type == TransactionType.inStock, onSelected: (s) => setState(() => _type = s ? TransactionType.inStock : TransactionType.outStock))),
        const SizedBox(width: 8),
        Expanded(child: ChoiceChip(label: const Text('خروج'), selected: _type == TransactionType.outStock, onSelected: (s) => setState(() => _type = s ? TransactionType.outStock : TransactionType.inStock))),
      ]),
      const SizedBox(height: 12),
      TextField(controller: _qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تعداد', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _boxCode, decoration: const InputDecoration(labelText: 'کد سایلنت‌باکس', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _recipient, decoration: const InputDecoration(labelText: 'نام تحویل‌گیرنده', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _driver, decoration: const InputDecoration(labelText: 'نام راننده', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _notes, decoration: const InputDecoration(labelText: 'توضیحات', border: OutlineInputBorder())),
    ])), actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
      ElevatedButton(onPressed: () async {
        if (_selected == null) return;
        final q = int.tryParse(_qty.text) ?? 0;
        if (q <= 0) return;
        await _db.insertTransaction(Transaction(productId: _selected!.id!, type: _type, quantity: q,
          silentBoxCode: _boxCode.text.trim().isEmpty ? null : _boxCode.text.trim(),
          recipientName: _recipient.text.trim().isEmpty ? null : _recipient.text.trim(),
          driverName: _driver.text.trim().isEmpty ? null : _driver.text.trim(),
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(), date: DateTime.now()));
        widget.onDone();
        if (mounted) Navigator.pop(context);
      }, child: const Text('ثبت')),
    ]);
  }
}
EOF

# screens/reports_screen.dart
cat > lib/screens/reports_screen.dart << 'EOF'
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/product.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _db = DatabaseHelper();
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final list = await _db.getProducts();
    setState(() { _products = list; _loading = false; });
  }

  double get _totalValue => _products.fold(0, (s, p) => s + p.totalValue);
  int get _totalQty => _products.fold(0, (s, p) => s + p.quantity);

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('گزارش‌ها'), actions: [
      IconButton(icon: const Icon(Icons.file_download), onPressed: _export),
    ]), body: _loading ? const Center(child: CircularProgressIndicator())
      : ListView(padding: const EdgeInsets.all(16), children: [
        _summaryCard('ارزش کل انبار', _fmt(_totalValue), 'تومان', Icons.account_balance_wallet, Colors.purple),
        const SizedBox(height: 12),
        _summaryCard('تعداد کل اقلام', '${_products.length}', 'قلم', Icons.inventory, Colors.blue),
        const SizedBox(height: 12),
        _summaryCard('موجودی کل', '$_totalQty', 'واحد', Icons.widgets, Colors.green),
        const SizedBox(height: 24),
        const Text('لیست کامل قطعات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ..._products.map(_productRow),
      ]));
  }

  Widget _summaryCard(String title, String value, String unit, IconData icon, Color color) {
    return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)), const SizedBox(width: 16),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.grey)),
          Text('$value $unit', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color))])]));
  }

  Widget _productRow(Product p) {
    return Card(margin: const EdgeInsets.only(bottom: 6), child: ListTile(dense: true,
      title: Text(p.name, style: const TextStyle(fontSize: 14)),
      subtitle: Text('${p.quantity} ${p.unit} × ${_fmt(p.purchasePrice)}'),
      trailing: Text('${_fmt(p.totalValue)} ت', style: const TextStyle(fontWeight: FontWeight.bold))));
  }

  Future<void> _export() async {
    final buffer = StringBuffer();
    buffer.writeln('گزارش انبار سایلنت‌باکس - ${DateTime.now()}');
    buffer.writeln('================================');
    buffer.writeln('ارزش کل: ${_fmt(_totalValue)} تومان');
    buffer.writeln('تعداد اقلام: ${_products.length}');
    buffer.writeln('موجودی کل: $_totalQty');
    buffer.writeln('================================');
    for (final p in _products) { buffer.writeln('${p.name} | ${p.partNumber} | ${p.quantity} ${p.unit} | ${_fmt(p.totalValue)} تومان'); }
    showDialog(context: context, builder: (_) => AlertDialog(title: const Text('خروجی گزارش'),
      content: SingleChildScrollView(child: SelectableText(buffer.toString())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('بستن'))]));
  }

  String _fmt(num n) => n.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
}
EOF

# main.dart
cat > lib/main.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/dashboard_screen.dart';
import 'screens/products_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/reports_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SilentBoxApp());
}

class SilentBoxApp extends StatelessWidget {
  const SilentBoxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'انبار سایلنت‌باکس', debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        useMaterial3: true),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fa', 'IR')],
      locale: const Locale('fa', 'IR'),
      home: const MainScreen());
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = const [DashboardScreen(), ProductsScreen(), TransactionsScreen(), ReportsScreen()];

  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'داشبورد'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'قطعات'),
          NavigationDestination(icon: Icon(Icons.swap_horiz), selectedIcon: Icon(Icons.swap_horiz), label: 'تراکنش‌ها'),
          NavigationDestination(icon: Icon(Icons.assessment_outlined), selectedIcon: Icon(Icons.assessment), label: 'گزارش‌ها'),
        ])));
  }
}
EOF

echo "✅ تمام فایل‌ها ساخته شدند!"
