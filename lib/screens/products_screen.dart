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
