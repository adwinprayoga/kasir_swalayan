// File: lib/pages/pos_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../services/payment_gateway_service.dart';
import '../services/receipt_service.dart';
import 'main_page.dart';

class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final Map<String, int> _cart = {};
  String _query = '';
  String _category = 'Semua';
  bool _busy = false;
  String? _pendingOrderId;

  int _calculateTotal(List<StoreProduct> products) => products.fold<int>(
        0,
        (sum, product) => sum + product.price * (_cart[product.id] ?? 0),
      );

  int get _itemCount => _cart.values.fold<int>(0, (sum, count) => sum + count);

  int _calculateCostTotal(List<StoreProduct> products) => products.fold<int>(
        0,
        (sum, product) => sum + product.cost * (_cart[product.id] ?? 0),
      );

  List<StoreProduct> _cartProducts(List<StoreProduct> products) =>
      products.where((product) => (_cart[product.id] ?? 0) > 0).toList();

  String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _showTransactionSuccessDialog(
    StoreTransaction tx, {
    int? cashReceived,
    int? change,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF08745F), size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Transaksi berhasil',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'No. Struk: ${tx.receiptNumber}',
              style: const TextStyle(color: Color(0xFF62756B), fontSize: 12),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4EF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total belanja',
                        style: TextStyle(color: Color(0xFF62756B), fontSize: 12),
                      ),
                      Text(
                        _rupiah(tx.totalAmount),
                        style: const TextStyle(
                          color: Color(0xFF19342C),
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  if (cashReceived != null && change != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tunai diterima',
                          style: TextStyle(color: Color(0xFF62756B), fontSize: 12),
                        ),
                        Text(
                          _rupiah(cashReceived),
                          style: const TextStyle(
                            color: Color(0xFF19342C),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Kembalian',
                          style: TextStyle(color: Color(0xFF62756B), fontSize: 12),
                        ),
                        Text(
                          _rupiah(change),
                          style: const TextStyle(
                            color: Color(0xFF08745F),
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Selesai'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              ReceiptService.openPreview(context, tx);
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF08745F),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.print_rounded, size: 18),
            label: const Text('Cetak Struk'),
          ),
        ],
      ),
    );
  }

  Color _tintFor(String category) => switch (category) {
        'Sembako' => const Color(0xFFFFF0D8),
        'Minuman' => const Color(0xFFE2F2FF),
        'Makanan' => const Color(0xFFFFE8E3),
        _ => const Color(0xFFE8EDE8),
      };

  void _changeQty(StoreProduct product, int delta) {
    if (_pendingOrderId != null) return;
    setState(() {
      final current = _cart[product.id] ?? 0;
      final next = current + delta;
      final maxQty = product.stock > 0 ? product.stock : 0;
      if (next <= 0) {
        _cart.remove(product.id);
      } else if (next <= maxQty && next <= 99) {
        _cart[product.id] = next;
      }
    });
  }

  Widget _quantityControl(
    StoreProduct product, {
    bool compact = false,
    VoidCallback? refreshSheet,
  }) {
    final quantity = _cart[product.id] ?? 0;
    final size = compact ? 30.0 : 36.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _qtyButton(
          Icons.remove,
          size,
          () {
            _changeQty(product, -1);
            refreshSheet?.call();
          },
          enabled: quantity > 0 && _pendingOrderId == null,
        ),
        SizedBox(width: compact ? 7 : 12),
        Text(
          '$quantity',
          style: TextStyle(
            fontSize: compact ? 14 : 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(width: compact ? 7 : 12),
        _qtyButton(
          Icons.add,
          size,
          () {
            _changeQty(product, 1);
            refreshSheet?.call();
          },
          enabled: quantity < product.stock &&
              quantity < 99 &&
              _pendingOrderId == null,
        ),
      ],
    );
  }

  Widget _qtyButton(
    IconData icon,
    double size,
    VoidCallback onPressed, {
    required bool enabled,
  }) =>
      SizedBox(
        width: size,
        height: size,
        child: IconButton.filledTonal(
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon, size: size * .52),
        ),
      );

  Future<void> _openCart() async {
    if (_cart.isEmpty || _busy) return;
    final height = MediaQuery.sizeOf(context).height * .84;
    final shouldCheckout = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, refreshSheet) {
          final allProducts = context.read<TransactionProvider>().products;
          final products = _cartProducts(allProducts);
          final total = _calculateTotal(allProducts);

          return Container(
            height: height,
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAF8),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC9D3CE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 18, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE1F3ED),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Color(0xFF08745F),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Keranjang belanja',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF18332C),
                                ),
                              ),
                              Text(
                                '$_itemCount barang dipilih',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF71817A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup keranjang',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: products.isEmpty
                        ? const Center(child: Text('Keranjang masih kosong'))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                            itemCount: products.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 9),
                            itemBuilder: (context, index) {
                              final product = products[index];
                              final quantity = _cart[product.id] ?? 0;
                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE8EEEA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: _tintFor(product.category),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        product.icon,
                                        color: const Color(0xFF315B4D),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1D332D),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${_rupiah(product.price)} / pcs',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF72817B),
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            _rupiah(product.price * quantity),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF08745F),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    _quantityControl(
                                      product,
                                      compact: true,
                                      refreshSheet: () => refreshSheet(() {}),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x140E3327),
                          blurRadius: 18,
                          offset: Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total belanja',
                              style: TextStyle(
                                color: Color(0xFF64746D),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _rupiah(total),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF18332C),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: products.isEmpty || _pendingOrderId != null
                              ? null
                              : () => Navigator.pop(sheetContext, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF08745F),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(
                            _pendingOrderId == null
                                ? 'Pilih metode pembayaran'
                                : 'Selesaikan pembayaran tertunda',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (shouldCheckout == true && mounted) {
      if (_pendingOrderId != null) {
        await _checkPendingPayment();
      } else {
        await _checkout(
          initialOrderId: 'KS-${DateTime.now().millisecondsSinceEpoch}',
        );
      }
    }
  }

  Future<void> _checkPendingPayment() async {
    final orderId = _pendingOrderId;
    final auth = context.read<AuthProvider>().currentEmployee;
    final txProvider = context.read<TransactionProvider>();
    if (orderId == null || auth == null || _busy) return;

    final allProducts = txProvider.products;
    final lines = _cartProducts(allProducts);
    final total = _calculateTotal(allProducts);
    final costTotal = _calculateCostTotal(allProducts);

    setState(() => _busy = true);
    try {
      final status = await PaymentGatewayService.getStatus(orderId);
      if (status == 'paid') {
        final tx = QrisTransaction(
          receiptNumber: orderId,
          items: lines
              .map(
                (p) => TransactionItem(
                  productId: p.id,
                  name: p.name,
                  quantity: _cart[p.id] ?? 1,
                  price: p.price.toDouble(),
                  cost: p.cost.toDouble(),
                ),
              )
              .toList(),
          totalAmount: total.toDouble(),
          costAmount: costTotal.toDouble(),
          date: DateTime.now(),
          employeeId: auth.uid,
          employeeName: auth.name,
        );
        await txProvider.addTransaction(tx);
        if (!mounted) return;
        setState(() {
          _cart.clear();
          _pendingOrderId = null;
        });
        await _showTransactionSuccessDialog(tx);
      } else if (status == 'cancel' || status == 'expire' || status == 'deny') {
        if (!mounted) return;
        setState(() => _pendingOrderId = null);
        _showMessage('Transaksi $orderId berstatus $status.');
      } else if (mounted) {
        _showMessage(
          'Status pembayaran: $status. Cek kembali setelah pembayaran.',
        );
      }
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _cancelPendingPayment({bool clearCart = false}) async {
    final orderId = _pendingOrderId;
    if (orderId == null || _busy) return false;

    setState(() => _busy = true);
    try {
      final status = await PaymentGatewayService.cancelPayment(orderId);
      if (!mounted) return false;
      setState(() {
        _pendingOrderId = null;
        if (clearCart) _cart.clear();
      });
      _showMessage('Pesanan $orderId dibatalkan ($status).');
      return true;
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _pickPaymentMethod(int total) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pilih metode pembayaran',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Total ${_rupiah(total)}',
                style: const TextStyle(fontSize: 15, color: Color(0xFF66756E)),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () => Navigator.pop(sheetContext, 'Tunai'),
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Bayar tunai'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(sheetContext, 'Midtrans'),
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('QRIS / pembayaran online (Midtrans)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changePaymentMethod() async {
    if (_cart.isEmpty || _busy) return;
    final txProvider = context.read<TransactionProvider>();
    final total = _calculateTotal(txProvider.products);

    final method = await _pickPaymentMethod(total);
    if (method == null || !mounted) return;

    if (_pendingOrderId != null) {
      final cancelled = await _cancelPendingPayment(clearCart: false);
      if (!cancelled || !mounted) return;
    }

    final newOrderId = 'KS-${DateTime.now().millisecondsSinceEpoch}';
    await _checkout(initialOrderId: newOrderId, preselectedMethod: method);
  }

  Future<void> _checkout({
    required String initialOrderId,
    String? preselectedMethod,
  }) async {
    if (_cart.isEmpty || _busy || _pendingOrderId != null) return;
    final auth = context.read<AuthProvider>().currentEmployee;
    final txProvider = context.read<TransactionProvider>();
    if (auth == null) return;

    final allProducts = txProvider.products;
    final lines = _cartProducts(allProducts);
    final total = _calculateTotal(allProducts);
    final costTotal = _calculateCostTotal(allProducts);

    final method = preselectedMethod ?? await _pickPaymentMethod(total);
    if (method == null || !mounted) return;

    setState(() => _busy = true);
    try {
      if (method == 'Tunai') {
        final cash = await showDialog<int>(
          context: context,
          builder: (_) =>
              CashPaymentDialog(total: total, formatAmount: _rupiah),
        );
        if (cash == null) return;
        if (cash < total) {
          throw Exception('Uang diterima kurang dari total belanja.');
        }
        final change = cash - total;
        final tx = CashTransaction(
          receiptNumber: initialOrderId,
          items: lines
              .map(
                (p) => TransactionItem(
                  productId: p.id,
                  name: p.name,
                  quantity: _cart[p.id] ?? 1,
                  price: p.price.toDouble(),
                  cost: p.cost.toDouble(),
                ),
              )
              .toList(),
          totalAmount: total.toDouble(),
          costAmount: costTotal.toDouble(),
          date: DateTime.now(),
          employeeId: auth.uid,
          employeeName: auth.name,
          cashReceived: cash.toDouble(),
          changeAmount: change.toDouble(),
        );
        await txProvider.addTransaction(tx);
        if (!mounted) return;
        setState(_cart.clear);
        await _showTransactionSuccessDialog(
          tx,
          cashReceived: cash,
          change: change,
        );
      } else {
        final redirect = await PaymentGatewayService.createSnapPayment(
          orderId: initialOrderId,
          amount: total,
          items: lines
              .map(
                (p) => {
                  'id': p.id,
                  'name': p.name,
                  'price': p.price,
                  'quantity': _cart[p.id],
                },
              )
              .toList(),
        );
        if (mounted) setState(() => _pendingOrderId = initialOrderId);
        final opened = await PaymentGatewayService.openPaymentPage(redirect);
        if (!opened) throw Exception('Tidak bisa membuka halaman pembayaran.');
        if (!mounted) return;

        final action = await showDialog<String>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Menunggu pembayaran'),
            content: Text(
              'Order $initialOrderId sedang menunggu pembayaran di Midtrans. Anda dapat mengecek status, mengganti metode, atau membatalkan pesanan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'cancel'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFBE123C),
                ),
                child: const Text('Batalkan'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'change'),
                child: const Text('Ganti bayar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'later'),
                child: const Text('Nanti'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, 'check'),
                child: const Text('Cek status'),
              ),
            ],
          ),
        );

        if (!mounted) return;
        setState(() => _busy = false);

        if (action == 'check') {
          await _checkPendingPayment();
        } else if (action == 'change') {
          await _changePaymentMethod();
        } else if (action == 'cancel') {
          await _cancelPendingPayment(clearCart: true);
        }
      }
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _productCard(StoreProduct product) {
    final quantity = _cart[product.id] ?? 0;
    final outOfStock = product.stock <= 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7EEEA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080B3D2F),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: outOfStock ? null : () => _changeQty(product, 1),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Center(
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: _tintFor(product.category),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Icon(
                          product.icon,
                          size: 34,
                          color: const Color(0xFF315B4D),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: outOfStock
                              ? const Color(0xFFFFE4E6)
                              : const Color(0xFFF0F5F2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          outOfStock ? 'Habis' : 'Stok ${product.stock}',
                          style: TextStyle(
                            color: outOfStock
                                ? const Color(0xFFBE123C)
                                : const Color(0xFF62756B),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    if (quantity > 0)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF08745F),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$quantity di keranjang',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                product.category.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF73837B),
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF19342C),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _rupiah(product.price),
                style: const TextStyle(
                  color: Color(0xFF08745F),
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 34,
                child: quantity == 0
                    ? OutlinedButton.icon(
                        onPressed: _pendingOrderId == null && !outOfStock
                            ? () => _changeQty(product, 1)
                            : null,
                        icon: const Icon(Icons.add, size: 17),
                        label: Text(outOfStock ? 'Stok Habis' : 'Tambah'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF08745F),
                          side: const BorderSide(color: Color(0xFFD3E6DD)),
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : Center(child: _quantityControl(product, compact: true)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pendingBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            color: Color(0xFFB45309),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Menunggu: $_pendingOrderId',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _changePaymentMethod,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: const Color(0xFF08745F),
            ),
            child: const Text('Ganti'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _cancelPendingPayment(clearCart: true),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: const Color(0xFFBE123C),
            ),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final employee = context.watch<AuthProvider>().currentEmployee;
    final products = context.watch<TransactionProvider>().products;
    final total = _calculateTotal(products);

    final categories = [
      'Semua',
      ...products.map((product) => product.category).toSet(),
    ];
    final visible = products.where((product) {
      final matchesQuery = '${product.name} ${product.category}'
          .toLowerCase()
          .contains(_query.toLowerCase());
      final matchesCategory =
          _category == 'Semua' || product.category == _category;
      return matchesQuery && matchesCategory;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF08745F),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kasir Swalayan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF19342C),
                  ),
                ),
                Text(
                  'MODE KASIR · CLOUD POS',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF809088),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (_pendingOrderId != null)
            IconButton(
              tooltip: 'Cek pembayaran',
              onPressed: _busy ? null : _checkPendingPayment,
              icon: const Icon(Icons.sync_rounded),
            ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => performLogout(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          if (_pendingOrderId != null) _pendingBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF086B57), Color(0xFF159477)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26086B57),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat bertugas, ${employee?.name.split(' ').first ?? 'Kasir'} 👋',
                          style: const TextStyle(
                            color: Color(0xFFD5F2E8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Mulai transaksi baru',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Pilih barang untuk dimasukkan ke keranjang',
                          style: TextStyle(
                            color: Color(0xFFD5F2E8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 53,
                    height: 53,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.shopping_cart_checkout_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Cari nama barang atau kategori',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF7D8B84),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(17),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(17),
                  borderSide: const BorderSide(color: Color(0xFFE7EEEA)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(17),
                  borderSide: const BorderSide(
                    color: Color(0xFF54A58F),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = categories[index];
                final selected = category == _category;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _category = category),
                  selectedColor: const Color(0xFF08745F),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF65756D),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF08745F)
                        : const Color(0xFFE2EAE5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 9),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daftar produk',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF19342C),
                    ),
                  ),
                ),
                Text(
                  '${visible.length} produk',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF7B8982),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? const Center(
                    child: Text(
                      'Barang tidak ditemukan',
                      style: TextStyle(color: Color(0xFF75847D)),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: .79,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) =>
                        _productCard(visible[index]),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 64,
            child: FilledButton(
              onPressed: _busy
                  ? null
                  : _pendingOrderId != null
                      ? _checkPendingPayment
                      : _itemCount == 0
                          ? null
                          : _openCart,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF08745F),
                disabledBackgroundColor: const Color(0xFFE2E9E5),
                foregroundColor: Colors.white,
                disabledForegroundColor: const Color(0xFF94A19A),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
              child: _busy
                  ? const SizedBox(
                      height: 21,
                      width: 21,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _itemCount > 0
                                ? Colors.white.withValues(alpha: .18)
                                : const Color(0xFFD7DFDA),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            _pendingOrderId != null
                                ? Icons.sync_rounded
                                : Icons.shopping_bag_outlined,
                            color: _itemCount > 0
                                ? Colors.white
                                : const Color(0xFF8B9991),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pendingOrderId != null
                                    ? 'Pembayaran tertunda'
                                    : _itemCount == 0
                                        ? 'Keranjang masih kosong'
                                        : '$_itemCount barang di keranjang',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: _itemCount > 0
                                      ? Colors.white
                                      : const Color(0xFF7B8982),
                                ),
                              ),
                              Text(
                                _pendingOrderId != null
                                    ? 'Tekan untuk cek status'
                                    : _itemCount == 0
                                        ? 'Tambahkan produk untuk mulai'
                                        : 'Ketuk untuk lihat dan atur barang',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _itemCount > 0
                                      ? const Color(0xFFD4EEE6)
                                      : const Color(0xFF9AA69F),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_itemCount > 0)
                          Text(
                            _rupiah(total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        const SizedBox(width: 7),
                        const Icon(Icons.chevron_right_rounded, size: 22),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class CashPaymentDialog extends StatefulWidget {
  const CashPaymentDialog({
    super.key,
    required this.total,
    required this.formatAmount,
  });

  final int total;
  final String Function(num) formatAmount;

  @override
  State<CashPaymentDialog> createState() => _CashPaymentDialogState();
}

class _CashPaymentDialogState extends State<CashPaymentDialog> {
  late final TextEditingController _cashController;

  int? get _cash =>
      int.tryParse(_cashController.text.replaceAll(RegExp(r'[^0-9]'), ''));

  @override
  void initState() {
    super.initState();
    _cashController = TextEditingController(text: widget.total.toString());
  }

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cash = _cash;
    final enough = cash != null && cash >= widget.total;
    final difference = cash == null ? 0 : cash - widget.total;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Pembayaran tunai',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF4EF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total belanja',
                  style: TextStyle(color: Color(0xFF62756B), fontSize: 12),
                ),
                Text(
                  widget.formatAmount(widget.total),
                  style: const TextStyle(
                    color: Color(0xFF19342C),
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cashController,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Uang diterima',
              hintText: 'Contoh: 100000',
              prefixText: 'Rp ',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: cash == null
                  ? const Color(0xFFF1F3F2)
                  : enough
                      ? const Color(0xFFEAF4EF)
                      : const Color(0xFFFFF0EB),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  cash == null
                      ? 'Kembalian'
                      : enough
                          ? 'Kembalian'
                          : 'Uang masih kurang',
                  style: TextStyle(
                    color: enough
                        ? const Color(0xFF62756B)
                        : const Color(0xFFAA4D3C),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  cash == null
                      ? '—'
                      : enough
                          ? widget.formatAmount(difference)
                          : widget.formatAmount(-difference),
                  style: TextStyle(
                    color: enough
                        ? const Color(0xFF08745F)
                        : const Color(0xFFAA4D3C),
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: enough ? () => Navigator.pop(context, cash) : null,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF08745F),
          ),
          child: const Text('Selesaikan'),
        ),
      ],
    );
  }
}