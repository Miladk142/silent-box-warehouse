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
