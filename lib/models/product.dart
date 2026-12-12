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
