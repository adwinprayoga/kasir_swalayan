// File: lib/pages/detail_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../services/receipt_service.dart';

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.transaction});

  final StoreTransaction transaction;

  String _rupiah(num amount) =>
      'Rp ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final isCash = transaction.getPaymentMethod() == 'Tunai';
    final cashTx = transaction is CashTransaction
        ? transaction as CashTransaction
        : null;
    final isPemilik =
        context.watch<AuthProvider>().currentEmployee?.isPemilik ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F7F5),
        title: const Text('Detail transaksi'),
        actions: [
          IconButton(
            tooltip: 'Cetak struk',
            icon: const Icon(Icons.print_rounded, color: Color(0xFF08745F)),
            onPressed: () => ReceiptService.openPreview(context, transaction),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF075E4D), Color(0xFF12866B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    isCash ? Icons.payments_outlined : Icons.qr_code_2_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  transaction.getPaymentMethod().toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFD1EFE5),
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _rupiah(transaction.totalAmount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  transaction.receiptNumber,
                  style: const TextStyle(
                    color: Color(0xFFD1EFE5),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: const Color(0xFFE7EEEA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Barang (${transaction.totalItemCount} item)',
                  style: const TextStyle(
                    color: Color(0xFF19342C),
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                ...transaction.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  color: Color(0xFF19342C),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.quantity} x ${_rupiah(item.price)}',
                                style: const TextStyle(
                                  color: Color(0xFF73827B),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _rupiah(item.subtotal),
                          style: const TextStyle(
                            color: Color(0xFF08745F),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 22),
                _detailRow('Tanggal', _date(transaction.date)),
                const Divider(height: 22),
                _detailRow('Kasir', transaction.employeeName),
                if (cashTx != null && cashTx.cashReceived != null) ...[
                  const Divider(height: 22),
                  _detailRow(
                    'Uang tunai diterima',
                    _rupiah(cashTx.cashReceived!),
                  ),
                  const Divider(height: 22),
                  _detailRow(
                    'Kembalian',
                    _rupiah(cashTx.effectiveChange ?? 0),
                  ),
                ],
                if (isPemilik && transaction.costAmount != null) ...[
                  const Divider(height: 22),
                  _detailRow(
                    'Harga modal tercatat',
                    _rupiah(transaction.costAmount!),
                  ),
                  const Divider(height: 22),
                  _detailRow(
                    'Laba kotor estimasi',
                    _rupiah(transaction.grossProfit!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ReceiptService.openPreview(context, transaction),
            icon: const Icon(Icons.print_rounded),
            label: const Text('Cetak Struk'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF08745F),
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
          if (isPemilik) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Hapus transaksi?'),
                    content: const Text(
                      'Transaksi ini akan dihapus permanen dari Cloud Firestore.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                if (transaction.id != null) {
                  await context
                      .read<TransactionProvider>()
                      .deleteTransaction(transaction.id!);
                }
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Hapus transaksi (Pemilik)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB4473B),
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: Color(0xFFE8C7C3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF73827B), fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Color(0xFF19342C),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
}