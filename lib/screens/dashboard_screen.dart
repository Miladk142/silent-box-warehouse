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
