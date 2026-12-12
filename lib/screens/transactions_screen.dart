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
