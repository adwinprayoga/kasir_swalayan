// File: lib/providers/transaction_provider.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/employee_model.dart';
import '../models/transaction_model.dart';

class StoreProduct {
  final String id;
  final String name;
  final String category;
  final int price;
  final int cost;
  final int stock;
  final int iconCode;

  const StoreProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.cost,
    required this.stock,
    required this.iconCode,
  });

  static const List<IconData> _knownIcons = [
    Icons.grain,
    Icons.opacity,
    Icons.cake_outlined,
    Icons.local_drink_outlined,
    Icons.water_drop_outlined,
    Icons.bakery_dining_outlined,
    Icons.ramen_dining,
    Icons.soap_outlined,
    Icons.inventory_2,
    Icons.inventory_2_outlined,
    Icons.fastfood_outlined,
    Icons.local_cafe_outlined,
    Icons.local_grocery_store_outlined,
    Icons.shopping_bag_outlined,
    Icons.cleaning_services_outlined,
    Icons.kitchen_outlined,
    Icons.icecream_outlined,
  ];

  IconData get icon {
    for (final item in _knownIcons) {
      if (item.codePoint == iconCode) return item;
    }
    return Icons.inventory_2_outlined;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'price': price,
        'cost': cost,
        'stock': stock,
        'icon_code': iconCode,
      };

  factory StoreProduct.fromMap(Map<String, dynamic> map, {String? docId}) {
    return StoreProduct(
      id: docId ?? map['id'] ?? '',
      name: map['name'] ?? 'Produk',
      category: map['category'] ?? 'Umum',
      price: (map['price'] as num?)?.toInt() ?? 0,
      cost: (map['cost'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      iconCode:
          (map['icon_code'] as num?)?.toInt() ?? Icons.inventory_2.codePoint,
    );
  }
}

class TransactionProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<StoreTransaction> _transactions = [];
  List<StoreProduct> _products = [];
  bool _isLoading = false;
  StreamSubscription? _txSubscription;
  StreamSubscription? _productSubscription;

  List<StoreTransaction> get transactions => _transactions;
  List<StoreProduct> get products => _products;
  bool get isLoading => _isLoading;

  Future<void> initForEmployee(Employee employee) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _seedInitialProductsIfEmpty();
    } catch (_) {}

    _listenProducts();
    _listenTransactions(employee);
  }

  Future<void> _seedInitialProductsIfEmpty() async {
    final snapshot = await _firestore.collection('products').limit(1).get();
    if (snapshot.docs.isNotEmpty) return;

    final defaults = <StoreProduct>[
      StoreProduct(
        id: 'BRG001',
        name: 'Beras Ramos 5 kg',
        category: 'Sembako',
        price: 73500,
        cost: 65000,
        stock: 25,
        iconCode: Icons.grain.codePoint,
      ),
      StoreProduct(
        id: 'BRG002',
        name: 'Minyak Goreng 1 L',
        category: 'Sembako',
        price: 18500,
        cost: 15500,
        stock: 40,
        iconCode: Icons.opacity.codePoint,
      ),
      StoreProduct(
        id: 'BRG003',
        name: 'Gula Pasir 1 kg',
        category: 'Sembako',
        price: 16500,
        cost: 14000,
        stock: 35,
        iconCode: Icons.cake_outlined.codePoint,
      ),
      StoreProduct(
        id: 'BRG004',
        name: 'Susu UHT 1 L',
        category: 'Minuman',
        price: 21000,
        cost: 17000,
        stock: 30,
        iconCode: Icons.local_drink_outlined.codePoint,
      ),
      StoreProduct(
        id: 'BRG005',
        name: 'Air Mineral 600 ml',
        category: 'Minuman',
        price: 4000,
        cost: 2500,
        stock: 60,
        iconCode: Icons.water_drop_outlined.codePoint,
      ),
      StoreProduct(
        id: 'BRG006',
        name: 'Roti Tawar',
        category: 'Makanan',
        price: 16000,
        cost: 12000,
        stock: 20,
        iconCode: Icons.bakery_dining_outlined.codePoint,
      ),
      StoreProduct(
        id: 'BRG007',
        name: 'Mi Instan',
        category: 'Makanan',
        price: 3500,
        cost: 2500,
        stock: 80,
        iconCode: Icons.ramen_dining.codePoint,
      ),
      StoreProduct(
        id: 'BRG008',
        name: 'Sabun Mandi',
        category: 'Kebutuhan',
        price: 6500,
        cost: 4500,
        stock: 45,
        iconCode: Icons.soap_outlined.codePoint,
      ),
    ];

    final batch = _firestore.batch();
    for (final p in defaults) {
      batch.set(_firestore.collection('products').doc(p.id), p.toMap());
    }
    await batch.commit();
  }

  void _listenProducts() {
    _productSubscription?.cancel();
    _productSubscription = _firestore
        .collection('products')
        .orderBy('id')
        .snapshots()
        .listen(
      (snapshot) {
        _products = snapshot.docs
            .map((doc) => StoreProduct.fromMap(doc.data(), docId: doc.id))
            .toList();
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  void _listenTransactions(Employee employee) {
    _txSubscription?.cancel();
    Query<Object?> query = _firestore.collection('transactions');
    if (employee.isKasir) {
      query = query.where('employee_id', isEqualTo: employee.uid);
    }

    _txSubscription = query.snapshots().listen(
      (snapshot) {
        final list = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final rawItems = (data['items'] as List<dynamic>?) ?? [];
          final parsedItems = rawItems
              .map((e) => TransactionItem.fromMap(Map<String, dynamic>.from(e)))
              .toList();

          if (parsedItems.isEmpty && data['item_name'] != null) {
            parsedItems.add(
              TransactionItem(
                productId: '-',
                name: data['item_name'].toString(),
                quantity: 1,
                price: (data['total_amount'] as num?)?.toDouble() ?? 0,
                cost: (data['cost_amount'] as num?)?.toDouble() ?? 0,
              ),
            );
          }

          final rawDate = data['date'];
          final parsedDate = rawDate is Timestamp
              ? rawDate.toDate()
              : DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now();

          final cost = (data['cost_amount'] as num?)?.toDouble();
          if (data['payment_method'] == 'Tunai') {
            return CashTransaction(
              id: doc.id,
              receiptNumber: data['receipt_number'] ?? '-',
              items: parsedItems,
              totalAmount: (data['total_amount'] as num?)?.toDouble() ?? 0,
              costAmount: cost,
              date: parsedDate,
              employeeId: data['employee_id'] ?? '',
              employeeName: data['employee_name'] ?? 'Kasir',
              cashReceived: (data['cash_received'] as num?)?.toDouble(),
              changeAmount: (data['change_amount'] as num?)?.toDouble(),
            );
          } else {
            return QrisTransaction(
              id: doc.id,
              receiptNumber: data['receipt_number'] ?? '-',
              items: parsedItems,
              totalAmount: (data['total_amount'] as num?)?.toDouble() ?? 0,
              costAmount: cost,
              date: parsedDate,
              employeeId: data['employee_id'] ?? '',
              employeeName: data['employee_name'] ?? 'Kasir',
            );
          }
        }).toList();

        list.sort((a, b) => b.date.compareTo(a.date));
        _transactions = list;
        _isLoading = false;
        notifyListeners();
      },
      onError: (_) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> addTransaction(StoreTransaction transaction) async {
    final batch = _firestore.batch();
    final txRef = _firestore.collection('transactions').doc();
    batch.set(txRef, transaction.toMap());

    for (final item in transaction.items) {
      if (item.productId.isNotEmpty && item.productId != '-') {
        final prodRef = _firestore.collection('products').doc(item.productId);
        batch.update(prodRef, {'stock': FieldValue.increment(-item.quantity)});
      }
    }

    await batch.commit();
  }

  Future<void> deleteTransaction(String id) async {
    await _firestore.collection('transactions').doc(id).delete();
  }

  Future<void> saveProduct(StoreProduct product) async {
    await _firestore
        .collection('products')
        .doc(product.id)
        .set(product.toMap(), SetOptions(merge: true));
  }

  Future<void> deleteProduct(String id) async {
    await _firestore.collection('products').doc(id).delete();
  }

  void clearListeners() {
    _txSubscription?.cancel();
    _productSubscription?.cancel();
    _transactions = [];
    _products = [];
  }

  @override
  void dispose() {
    clearListeners();
    super.dispose();
  }
}