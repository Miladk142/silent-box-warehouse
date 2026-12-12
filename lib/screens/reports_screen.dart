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
