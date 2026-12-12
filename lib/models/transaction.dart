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
