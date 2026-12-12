// File: lib/models/transaction_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionItem {
  final String productId;
  final String name;
  final int quantity;
  final double price;
  final double cost;

  const TransactionItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
    required this.cost,
  });

  double get subtotal => price * quantity;
  double get subtotalCost => cost * quantity;

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'name': name,
        'quantity': quantity,
        'price': price,
        'cost': cost,
        'subtotal': subtotal,
      };

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      productId: map['product_id'] ?? '',
      name: map['name'] ?? 'Barang',
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      cost: (map['cost'] as num?)?.toDouble() ?? 0,
    );
  }
}

abstract class StoreTransaction {
  const StoreTransaction({
    this.id,
    required this.receiptNumber,
    required this.items,
    required this.totalAmount,
    required this.date,
    required this.employeeId,
    required this.employeeName,
    this.costAmount,
  });

  final String? id;
  final String receiptNumber;
  final List<TransactionItem> items;
  final double totalAmount;
  final DateTime date;
  final String employeeId;
  final String employeeName;
  final double? costAmount;

  double? get grossProfit =>
      costAmount == null ? null : totalAmount - costAmount!;

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  String getPaymentMethod();

  String getReceiptHeader();

  Map<String, dynamic> toMap() => {
        'receipt_number': receiptNumber,
        'items': items.map((e) => e.toMap()).toList(),
        'total_amount': totalAmount,
        'cost_amount': costAmount,
        'date': Timestamp.fromDate(date),
        'payment_method': getPaymentMethod(),
        'employee_id': employeeId,
        'employee_name': employeeName,
      };
}

class CashTransaction extends StoreTransaction {
  const CashTransaction({
    super.id,
    required super.receiptNumber,
    required super.items,
    required super.totalAmount,
    required super.date,
    required super.employeeId,
    required super.employeeName,
    super.costAmount,
    this.cashReceived,
    this.changeAmount,
  });

  final double? cashReceived;
  final double? changeAmount;

  double? get effectiveChange =>
      changeAmount ?? (cashReceived != null ? cashReceived! - totalAmount : null);

  @override
  String getPaymentMethod() => 'Tunai';

  @override
  String getReceiptHeader() => 'Tunai: $receiptNumber';

  @override
  Map<String, dynamic> toMap() => {
        ...super.toMap(),
        if (cashReceived != null) 'cash_received': cashReceived,
        if (changeAmount != null) 'change_amount': changeAmount,
      };
}

class QrisTransaction extends StoreTransaction {
  const QrisTransaction({
    super.id,
    required super.receiptNumber,
    required super.items,
    required super.totalAmount,
    required super.date,
    required super.employeeId,
    required super.employeeName,
    super.costAmount,
  });

  @override
  String getPaymentMethod() => 'QRIS';

  @override
  String getReceiptHeader() => 'QRIS: $receiptNumber';
}